#!/usr/bin/env python3
"""Freight art (original, CC0): the player's automated outpost works, the cargo drone and the ending painting.
Painterly clustered shading, top-left light, 1px dark outlines on props.
Run from repo root:  python3 tools/gen_freight.py      (deterministic: every picture has its own seed)
Writes into assets/sprites/:
  freight_depot.png 576x80 (6 frames 96x80: marius, tycho, shackleton, kryos, verdance, sirocco; base y=78)
  freighter.png 192x64 (3 frames 64x64: parked, small thrust, big thrust with legs folded; feet/exhaust reach y=63)
  ending.png 640x360 (the homestead at nightfall from across the lake; bottom 110px stays calm for text)
"""
import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(ROOT, "assets", "sprites")
OUT = (22, 18, 34, 255)


def pal(*hexes):
    return [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for h in hexes]


# dark -> light ramps
METAL = pal("34344a", "52566c", "777e90", "a2a8b0", "ccd0cc", "f0f0e4")
IRON = pal("14121e", "232232", "35354a", "4c4e64", "6c7084", "989cae")
ORANGE = pal("6a2418", "a2441c", "d4701e", "f29c30", "ffcc60")
AMBER = pal("8a2c0a", "c4500c", "f0800e", "ffb428", "ffe888")
REGOLITH = pal("4a4250", "686068", "8a8280", "aca498", "d0c8b4")
ORE = pal("0c0c18", "181a2c", "2a2e48", "4a5478", "8ea4d0")
WOOD = pal("30182a", "502a2e", "784432", "a26638", "cc9250")
THATCH = pal("54341c", "80561e", "ae8028", "d4aa3c", "f0d468")
VINE = pal("16361e", "285424", "447a2a", "70a232", "a8c848")
ICE = pal("2c4a78", "4676a8", "6ea8cc", "a6d8e8", "e4fafc")
SNOW = pal("6c7cac", "9cb0d4", "c8dcee", "e8f4fa", "ffffff")
WOOL = pal("7c6470", "a89088", "d0bca4", "eee0c0", "fff8e0")
PADDED = pal("2a1c3c", "4a2848", "763450", "a24a54", "c86c60")
CANVAS_C = pal("7a3a48", "b0604c", "d89264", "f0c088", "fce4b4")
CLOTH2 = pal("1c3c52", "24606a", "34887c", "5cb090", "9cd4a8")
SALT = pal("a06888", "cc90a4", "ecbcc0", "fadcd8", "fff6f0")
SACK = pal("4c2c30", "74482e", "9c6c3a", "c29450", "e0bc74")
GLASS = pal("1e4a6a", "3478a0", "5cb0c4", "a4e0de", "eefffa")


# ---------------------------------------------------------------- helpers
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


def mask(w, h, ellipses=(), polys=(), lines=(), rects=()):
    m = Image.new("1", (w, h), 0)
    d = ImageDraw.Draw(m)
    for e in ellipses:
        d.ellipse(e, fill=1)
    for p in polys:
        d.polygon(p, fill=1, outline=1)
    for r in rects:
        d.rectangle(r, fill=1)
    for pts, width in lines:
        d.line(pts, fill=1, width=width, joint="curve")
    box = m.getbbox()
    if not box:
        return set()
    return {(x, y) for y in range(box[1], box[3]) for x in range(box[0], box[2]) if m.getpixel((x, y))}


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


def paint(im, m, ramp, rng, grain=0.2, bias=0.0, outline=OUT, form=0.5):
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


def shape(im, rng, ramp, grain=0.2, bias=0.0, form=0.5, outline=OUT, **geo):
    m = mask(im.width, im.height, **geo)
    paint(im, m, ramp, rng, grain=grain, bias=bias, form=form, outline=outline)
    return m


def rect(im, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(im, x, y, c)


def line(im, pts, c, width=1):
    ImageDraw.Draw(im).line(pts, fill=c, width=width)


def strut(im, p0, p1, ramp, width=2):
    """An outlined pole or girder."""
    m = mask(im.width, im.height, lines=[([p0, p1], width)])
    outline_of(im, m)
    for x, y in m:
        put(im, x, y, ramp[3] if (x - 1, y) not in m else ramp[2] if (x + 1, y) in m else ramp[1])


def cylinder(im, rng, x0, y0, x1, y1, ramp, cap=4):
    """Upright drum with a visible elliptical top."""
    body = mask(im.width, im.height, rects=[(x0, y0, x1, y1 - cap // 2)], ellipses=[(x0, y1 - cap, x1, y1)])
    n = len(ramp)
    for x, y in body:
        u = (x - x0) / max(1, x1 - x0)
        v = 0.95 - abs(u - 0.28) * 1.15 + rng.uniform(-0.04, 0.04)
        put(im, x, y, ramp[max(0, min(n - 1, int(v * n)))])
    outline_of(im, body)
    top = mask(im.width, im.height, ellipses=[(x0, y0 - cap // 2, x1, y0 + cap // 2 + 1)])
    paint(im, top, ramp[max(0, n - 3):], rng, grain=0.1)


def crate(im, rng, x, y, w, h, ramp=WOOD, top=4):
    """Crate with a lit lid; (x, y) is the lid's top-left."""
    shape(im, rng, ramp[2:], grain=0.1, rects=[(x, y, x + w, y + top)])
    shape(im, rng, ramp[:4], grain=0.12, rects=[(x, y + top + 1, x + w, y + h)])
    line(im, [(x + 2, y + top + 3), (x + w - 2, y + h - 2)], ramp[0])
    line(im, [(x + 1, y + top + 2), (x + w - 1, y + top + 2)], ramp[3])
    line(im, [(x + 1, y + h - 1), (x + w - 1, y + h - 1)], ramp[2])


def glow(im, cx, cy, r, c, a=110):
    """Stepped halo painted over whatever is there (and into empty space)."""
    g = canvas(im.width, im.height)
    d = ImageDraw.Draw(g)
    for k, f in ((1.0, 0.25), (0.68, 0.55), (0.42, 1.0)):
        rr = r * k
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=c[:3] + (int(a * f),))
    im.alpha_composite(g)


def lamp(im, cx, cy, halo=7):
    """A small amber beacon."""
    glow(im, cx, cy, halo, AMBER[3])
    m = mask(im.width, im.height, ellipses=[(cx - 2, cy - 3, cx + 2, cy + 2)])
    for x, y in m:
        put(im, x, y, AMBER[3])
    outline_of(im, m)
    put(im, cx - 1, cy - 2, AMBER[4])
    put(im, cx, cy - 2, AMBER[4])
    put(im, cx - 1, cy - 1, AMBER[4])
    put(im, cx + 1, cy + 1, AMBER[2])


def sign(im, x=2, base=77):
    """The shared 'this one is yours' sign: a post, a deep blue board and a brass lantern. 15x20."""
    y = base - 19
    rect(im, x + 5, y + 14, x + 9, base, OUT)
    rect(im, x + 6, y + 14, x + 6, base - 1, WOOD[3])
    rect(im, x + 7, y + 14, x + 8, base - 1, WOOD[2])
    rect(im, x, y, x + 14, y + 15, OUT)
    rect(im, x + 1, y + 1, x + 13, y + 14, WOOD[3])
    rect(im, x + 1, y + 1, x + 13, y + 1, WOOD[4])
    rect(im, x + 13, y + 2, x + 13, y + 14, WOOD[2])
    rect(im, x + 2, y + 2, x + 12, y + 13, (30, 40, 72, 255))
    # lantern emblem
    cx = x + 7
    for dx, dy in ((-1, 3), (0, 2), (1, 3)):
        put(im, cx + dx, y + dy, THATCH[3])
    rect(im, cx - 3, y + 4, cx + 3, y + 4, THATCH[3])
    rect(im, cx - 2, y + 5, cx + 2, y + 10, AMBER[3])
    rect(im, cx - 3, y + 5, cx - 3, y + 10, THATCH[2])
    rect(im, cx + 3, y + 5, cx + 3, y + 10, THATCH[1])
    rect(im, cx - 1, y + 6, cx, y + 8, AMBER[4])
    rect(im, cx - 3, y + 11, cx + 3, y + 11, THATCH[3])
    rect(im, cx - 1, y + 12, cx + 1, y + 12, THATCH[2])


def under_shadow(im, cx, cy, rx, ry, c=(20, 14, 44), a=85):
    s = canvas(im.width, im.height)
    cy = min(cy, im.height - 2 - ry)
    ImageDraw.Draw(s).ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=c + (a,))
    s.alpha_composite(im)
    im.paste(s)


def heap(im, rng, cx, base, rx, h, ramp):
    """A mound of loose material with a few lumps."""
    m = shape(im, rng, ramp, grain=0.35, form=0.7,
              polys=[[(cx - rx, base), (cx - rx * 0.55, base - h * 0.6), (cx - 2, base - h), (cx + 3, base - h + 1),
                      (cx + rx * 0.6, base - h * 0.55), (cx + rx, base)]])
    for _ in range(int(rx * h / 12)):
        x, y = rng.choice(sorted(m))
        if (x + 2, y + 2) in m:
            put(im, x, y, ramp[-1])
            put(im, x + 1, y, ramp[-2])
            put(im, x + 1, y + 1, ramp[1])


# ---------------------------------------------------------------- depots (96x80, base y=78)
def marius():
    rng = random.Random(2001)
    im = canvas(96, 80)
    # back legs, then the bin
    for p0, p1 in (((26, 44), (24, 68)), ((52, 44), (54, 68))):
        strut(im, p0, p1, IRON)
    heap(im, rng, 39, 27, 20, 11, REGOLITH)
    shape(im, rng, METAL[1:], grain=0.08, form=0.8, polys=[[(16, 24), (62, 24), (62, 34), (16, 34)]])
    shape(im, rng, METAL[:5], grain=0.08, form=0.8, polys=[[(16, 35), (62, 35), (49, 56), (29, 56)]])
    shape(im, rng, ORANGE[1:], grain=0.1, rects=[(16, 28, 62, 32)])
    for x in (20, 30, 48, 58):
        put(im, x, 26, METAL[0])
        put(im, x, 25, METAL[5])
    line(im, [(29, 36), (35, 55)], METAL[1])
    line(im, [(49, 36), (44, 55)], METAL[1])
    shape(im, rng, IRON[1:], rects=[(34, 57, 44, 61)])
    for p0, p1 in (((19, 35), (16, 76)), ((59, 35), (62, 76))):
        strut(im, p0, p1, METAL, 3)
    line(im, [(18, 62), (60, 72)], OUT)
    line(im, [(18, 72), (60, 62)], OUT)
    for x in (16, 62):
        shape(im, rng, IRON[1:], rects=[(x - 3, 75, x + 3, 77)])
    heap(im, rng, 39, 77, 13, 10, REGOLITH)
    for y in (63, 65, 66):
        put(im, 39 + (y % 2), y, REGOLITH[4])
    # conveyor climbing from the right into the bin
    strut(im, (76, 55), (76, 76), IRON)
    strut(im, (69, 42), (69, 76), IRON)
    shape(im, rng, IRON[:4], grain=0.05, polys=[[(58, 21), (63, 18), (93, 68), (88, 73)]])
    line(im, [(63, 19), (92, 67)], METAL[4])
    line(im, [(59, 23), (87, 71)], METAL[2])
    for i in range(1, 8):
        x, y = 60 + i * 3.8, 21 + i * 6.3
        line(im, [(x, y + 1), (x + 4, y - 2)], IRON[5])
    for cx, cy in ((61, 21), (89, 69)):
        shape(im, rng, METAL[1:], ellipses=[(cx - 3, cy - 3, cx + 3, cy + 3)])
        put(im, cx, cy, OUT)
    for x, y in ((70, 31), (79, 47), (85, 58)):
        shape(im, rng, REGOLITH[1:], ellipses=[(x - 3, y - 3, x + 3, y + 1)])
    heap(im, rng, 85, 77, 9, 6, REGOLITH)
    # lamp mast
    strut(im, (20, 23), (20, 11), METAL)
    lamp(im, 20, 9, 9)
    sign(im, 1)
    under_shadow(im, 50, 76, 45, 3)
    return im


def tycho():
    rng = random.Random(2002)
    im = canvas(96, 80)
    dark = IRON[1:]
    # exhaust stack
    cylinder(im, rng, 50, 18, 57, 44, IRON, 4)
    shape(im, rng, ORANGE[:4], rects=[(49, 22, 58, 24)])
    # intake hopper heaped with ore
    heap(im, rng, 32, 28, 15, 10, ORE)
    shape(im, rng, IRON[2:], grain=0.08, form=0.8, polys=[[(14, 24), (50, 24), (44, 38), (21, 38)]])
    line(im, [(15, 25), (49, 25)], IRON[5])
    # body: top face then front
    shape(im, rng, IRON[3:], grain=0.12, polys=[[(18, 37), (58, 37), (62, 43), (14, 43)]])
    shape(im, rng, dark[:4], grain=0.15, rects=[(14, 44, 62, 72)])
    line(im, [(15, 45), (61, 45)], IRON[4])
    for x in (17, 59):
        for y in (48, 58, 68):
            put(im, x, y, IRON[5])
            put(im, x + 1, y + 1, OUT)
    # crushing jaws: two toothed rollers in a mouth
    rect(im, 21, 50, 49, 67, OUT)
    rect(im, 22, 51, 48, 66, IRON[0])
    for cy, off in ((54, 0), (63, 3)):
        shape(im, rng, METAL[:4], grain=0.05, rects=[(23, cy - 2, 47, cy + 2)])
        for x in range(24 + off, 46, 6):
            d = 4 if cy == 54 else -4
            shape(im, rng, METAL[2:], polys=[[(x, cy + d // 2), (x + 4, cy + d // 2), (x + 2, cy + d + d // 4)]])
    for x, y in ((29, 58), (37, 59), (42, 57)):
        shape(im, rng, ORE[1:], ellipses=[(x - 2, y - 2, x + 1, y + 1)])
    # hazard strip and status lights
    for x in range(15, 62):
        for y in range(69, 72):
            put(im, x, y, ORANGE[3] if ((x + y) // 3) % 2 else IRON[0])
    rect(im, 52, 50, 59, 55, OUT)
    rect(im, 53, 51, 54, 54, (96, 230, 190, 255))
    rect(im, 56, 51, 58, 54, (230, 70, 60, 255))
    for x in (16, 52):
        shape(im, rng, IRON[:3], rects=[(x, 73, x + 8, 77)])
    # ilmenite crates
    for x, y, w, h in ((66, 59, 14, 18), (82, 63, 11, 14), (69, 44, 13, 14)):
        crate(im, rng, x, y, w, h, IRON, 4)
        heap(im, rng, x + w // 2, y + 3, w // 2 - 1, 6, ORE)
        rect(im, x + w // 2 - 2, y + 9, x + w // 2 + 2, y + 10, ORANGE[3])
        for gx in (x + w // 2 - 2, x + w // 2 + 2):
            put(im, gx, y - 1, (190, 214, 255, 255))
    heap(im, rng, 62, 77, 7, 5, ORE)
    lamp(im, 17, 34, 6)
    sign(im, 1)
    under_shadow(im, 50, 76, 45, 3)
    return im


def frost(im, rng, m, amount=0.9):
    """Rime along the upper edges of a pixel set, with a few icicles hanging from the lower ones."""
    for x, y in sorted(m):
        if (x, y - 1) not in m or (x, y - 2) not in m:
            if rng.random() < amount:
                put(im, x, y, SNOW[4] if rng.random() < 0.6 else SNOW[3])
        elif (x, y - 4) not in m and rng.random() < 0.35:
            put(im, x, y, SNOW[2])


def icicles(im, rng, x0, x1, y, step=4):
    for x in range(x0, x1, step):
        n = rng.randint(2, 5)
        for i in range(n):
            put(im, x, y + i, ICE[4] if i < n - 1 else ICE[3])
            if i < n // 2:
                put(im, x + 1, y + i, ICE[2])


def shackleton():
    rng = random.Random(2003)
    im = canvas(96, 80)
    # derrick: two splayed legs with cross bracing and a head block
    for y0, y1 in ((24, 38), (38, 54), (54, 72)):
        hw0, hw1 = 4 + (y0 - 14) * 0.24, 4 + (y1 - 14) * 0.24
        line(im, [(34 - hw0, y0), (34 + hw1, y1)], OUT, 1)
        line(im, [(34 + hw0, y0), (34 - hw1, y1)], OUT, 1)
        line(im, [(34 - hw0, y0), (34 + hw0, y0)], METAL[2], 1)
    strut(im, (30, 14), (16, 75), METAL, 3)
    strut(im, (38, 14), (52, 75), METAL, 3)
    shape(im, rng, ORANGE[1:], rects=[(27, 11, 41, 17)])
    lamp(im, 34, 8, 8)
    # drill string, motor and auger
    rect(im, 32, 18, 36, 34, OUT)
    rect(im, 33, 18, 34, 34, METAL[4])
    rect(im, 35, 18, 35, 34, METAL[2])
    shape(im, rng, ORANGE, grain=0.08, rects=[(27, 32, 41, 44)])
    rect(im, 29, 35, 39, 36, IRON[1])
    rect(im, 29, 39, 39, 40, IRON[1])
    shape(im, rng, METAL[1:], rects=[(32, 45, 36, 56)])
    shape(im, rng, METAL[1:5], polys=[[(28, 56), (40, 56), (34, 71)]])
    for y in (59, 63, 67):
        w = int((71 - y) * 0.4) + 1
        line(im, [(34 - w, y + 1), (34 + w, y - 2)], IRON[2])
        line(im, [(34 - w, y), (34 + w, y - 3)], METAL[5])
    # bore hole and ice chips
    shape(im, rng, ICE[1:], grain=0.25, ellipses=[(22, 68, 46, 77)])
    shape(im, rng, ICE[:2], ellipses=[(28, 69, 40, 73)], outline=None)
    shape(im, rng, METAL[2:], polys=[[(31, 64), (37, 64), (34, 71)]])
    for x, y, s in ((21, 73, 3), (45, 72, 4), (50, 74, 2), (26, 74, 2), (42, 66, 1), (25, 65, 1)):
        shape(im, rng, ICE[2:], polys=[[(x - s, y), (x, y - s), (x + s, y), (x, y + s // 2 + 1)]])
    # frosted tank on saddles
    for x in (61, 83):
        shape(im, rng, IRON[1:4], rects=[(x, 66, x + 5, 77)])
    tank = mask(96, 80, rects=[(61, 42, 88, 68)], ellipses=[(55, 42, 69, 68), (80, 42, 93, 68)])
    for x, y in tank:
        v = 0.98 - abs((y - 42) / 26.0 - 0.28) * 1.2 + rng.uniform(-0.05, 0.05)
        put(im, x, y, ICE[max(0, min(4, int(v * 5)))])
    outline_of(im, tank)
    for x in (66, 83):
        line(im, [(x, 43), (x, 67)], METAL[1])
        line(im, [(x + 1, 43), (x + 1, 67)], METAL[3])
    frost(im, rng, tank)
    for _ in range(46):
        x, y = rng.randint(57, 91), rng.randint(46, 58)
        if (x, y) in tank:
            put(im, x, y, SNOW[3])
    shape(im, rng, METAL[2:], ellipses=[(71, 51, 79, 59)])
    line(im, [(75, 55), (77, 53)], (200, 60, 60, 255))
    icicles(im, rng, 62, 90, 68, 5)
    # valve and pipe from the rig to the tank
    for pts in ([(40, 36), (64, 36), (64, 41)],):
        m = mask(96, 80, lines=[(pts, 3)])
        outline_of(im, m)
        for x, y in m:
            put(im, x, y, METAL[3] if (x, y - 1) not in m else METAL[2])
    shape(im, rng, ORANGE[1:], ellipses=[(50, 32, 56, 38)])
    frost(im, rng, mask(96, 80, rects=[(27, 11, 41, 13)]))
    heap(im, rng, 56, 77, 7, 5, SNOW)
    sign(im, 1)
    under_shadow(im, 50, 76, 45, 3, (30, 40, 90))
    return im


def fleece(im, rng, cx, cy, w=17, h=13):
    """A tied bale of fleece: lumpy cloud outline, curls and two cords."""
    es = [(cx - w // 2 + 1, cy - h // 2 + 2, cx + w // 2 - 1, cy + h // 2)]
    for i in range(4):
        x = cx - w // 2 + 2 + i * (w - 4) / 3
        es.append((x - 3, cy - h // 2, x + 3, cy - h // 2 + 6))
    es += [(cx - w // 2, cy - 3, cx - w // 2 + 6, cy + 4), (cx + w // 2 - 6, cy - 3, cx + w // 2, cy + 4)]
    m = shape(im, rng, WOOL, grain=0.18, bias=0.06, ellipses=es)
    for _ in range(9):
        x, y = rng.randint(cx - w // 2 + 2, cx + w // 2 - 3), rng.randint(cy - h // 2 + 2, cy + h // 2 - 3)
        for dx, dy, c in ((0, 0, WOOL[4]), (1, 0, WOOL[4]), (2, 1, WOOL[1]), (1, 2, WOOL[1])):
            put(im, x + dx, y + dy, c)
    for x in (cx - w // 4, cx + w // 4):
        for y in range(cy - h // 2, cy + h // 2 + 1):
            if (x, y) in m:
                put(im, x, y, PADDED[2])


def kryos():
    rng = random.Random(2004)
    im = canvas(96, 80)
    # stove pipe
    shape(im, rng, IRON[1:5], rects=[(50, 12, 55, 30)])
    shape(im, rng, IRON[2:], rects=[(48, 10, 57, 13)])
    for x, y, r in ((59, 8, 3), (64, 5, 2)):
        shape(im, rng, SNOW[1:4], ellipses=[(x - r, y - r, x + r, y + r)], outline=None)
    # padded walls
    shape(im, rng, PADDED[1:], grain=0.1, rects=[(12, 42, 62, 75)])
    for x in range(20, 62, 10):
        line(im, [(x, 43), (x, 74)], PADDED[0])
        line(im, [(x + 1, 43), (x + 1, 74)], PADDED[3])
    for y in (54, 65):
        for x in range(15, 62, 5):
            put(im, x, y, PADDED[4])
            put(im, x, y + 1, PADDED[0])
    shape(im, rng, WOOD[:3], rects=[(10, 74, 64, 77)])
    # door ajar with warm light
    rect(im, 27, 53, 45, 75, OUT)
    rect(im, 28, 54, 44, 74, WOOD[3])
    rect(im, 31, 56, 41, 74, AMBER[2])
    rect(im, 31, 56, 38, 70, AMBER[3])
    rect(im, 33, 58, 36, 64, AMBER[4])
    fleece(im, rng, 36, 71, 11, 8)
    # pitched roof wearing a thick snow cap
    shape(im, rng, PADDED[:4], polys=[[(7, 43), (24, 24), (50, 24), (67, 43)]])
    cap = [(7, 40), (22, 23), (28, 20), (46, 20), (52, 23), (67, 40), (66, 43), (61, 41), (57, 45), (51, 40),
           (44, 43), (38, 39), (31, 44), (24, 40), (18, 45), (13, 41), (8, 44)]
    m = shape(im, rng, SNOW[1:], grain=0.08, form=0.75, bias=0.08, polys=[cap])
    for x, y in m:
        if (x, y + 1) not in m or (x, y + 2) not in m:
            put(im, x, y, SNOW[1])
    icicles(im, rng, 10, 26, 46, 5)
    icicles(im, rng, 50, 66, 46, 6)
    lamp(im, 23, 57, 8)
    shape(im, rng, SNOW[1:4], rects=[(47, 52, 58, 60)])
    rect(im, 49, 54, 56, 58, (36, 60, 100, 255))
    rect(im, 52, 53, 52, 59, SNOW[2])
    # bales
    fleece(im, rng, 74, 70, 19, 14)
    fleece(im, rng, 86, 71, 14, 12)
    fleece(im, rng, 78, 58, 18, 13)
    heap(im, rng, 63, 77, 6, 4, SNOW)
    heap(im, rng, 91, 77, 4, 3, SNOW)
    sign(im, 1)
    under_shadow(im, 50, 76, 46, 3, (30, 40, 90))
    return im


def jar(im, rng, x, base, w=8, h=10):
    y = base - h
    m = shape(im, rng, AMBER, grain=0.08, ellipses=[(x, y + 2, x + w, base)], rects=[(x + 2, y + 1, x + w - 2, y + 4)])
    if (x + 2, y + 4) in m:
        put(im, x + 2, y + 4, (255, 250, 210, 255))
        put(im, x + 2, y + 5, (255, 250, 210, 255))
    shape(im, rng, WOOD[2:], rects=[(x + 2, y - 1, x + w - 2, y + 1)])


def vine_bundle(im, rng, cx, cy, rx=8, ry=5):
    m = shape(im, rng, VINE, grain=0.3, ellipses=[(cx - rx, cy - ry, cx + rx, cy + ry)])
    for i in range(-ry + 2, ry, 3):
        for x in range(cx - rx + 1, cx + rx):
            y = cy + i + int(round(math.sin((x - cx) * 0.8 + i) * 1.1))
            if (x, y) in m:
                put(im, x, y, VINE[1])
                if (x, y - 1) in m:
                    put(im, x, y - 1, VINE[4] if x < cx else VINE[3])
    for y in range(cy - ry, cy + ry + 1):
        if (cx, y) in m:
            put(im, cx, y, SACK[3])
            put(im, cx + 1, y, SACK[1])


def verdance():
    rng = random.Random(2005)
    im = canvas(96, 80)
    for x in (18, 32, 50, 64):
        strut(im, (x, 54), (x, 76), WOOD, 3)
    line(im, [(20, 58), (31, 72)], OUT, 2)
    line(im, [(62, 58), (51, 72)], OUT, 2)
    # walls
    shape(im, rng, WOOD[1:4], grain=0.08, rects=[(19, 32, 62, 55)])
    for x in range(24, 62, 5):
        line(im, [(x, 33), (x, 54)], WOOD[1])
        line(im, [(x + 1, 33), (x + 1, 54)], WOOD[3])
    rect(im, 33, 38, 47, 55, OUT)
    rect(im, 34, 39, 46, 55, (58, 30, 30, 255))
    rect(im, 36, 41, 44, 55, (110, 56, 30, 255))
    jar(im, rng, 36, 54, 8, 10)
    glow(im, 40, 49, 7, AMBER[3], 70)
    rect(im, 51, 40, 58, 47, OUT)
    rect(im, 52, 41, 57, 46, AMBER[3])
    rect(im, 54, 41, 54, 46, WOOD[1])
    # deck
    shape(im, rng, WOOD[2:], grain=0.1, rects=[(10, 55, 72, 59)])
    for x in range(16, 72, 7):
        line(im, [(x, 55), (x, 59)], WOOD[1])
    for x in (11, 69):
        strut(im, (x, 46), (x, 54), WOOD)
    line(im, [(12, 48), (18, 50)], SACK[3])
    line(im, [(63, 50), (69, 48)], SACK[3])
    # thatch roof in two shaggy tiers
    def thatch(poly):
        m = shape(im, rng, THATCH, grain=0.15, polys=[poly])
        for _ in range(len(m) // 9):
            x, y = rng.choice(sorted(m))
            for i in range(rng.randint(2, 4)):
                sx = x + (-1 if x < 40 else 1) * (i // 2)
                if (sx, y + i) in m:
                    put(im, sx, y + i, THATCH[1] if x > 36 else THATCH[3])
    thatch([(8, 37), (24, 20), (56, 20), (73, 37), (68, 35), (64, 39), (58, 35), (52, 39), (45, 35), (38, 39),
            (31, 35), (24, 39), (18, 35), (13, 39)])
    thatch([(23, 23), (37, 9), (44, 9), (58, 23), (52, 21), (47, 25), (41, 21), (35, 25), (29, 21)])
    strut(im, (37, 10), (34, 5), WOOD)
    strut(im, (43, 10), (46, 5), WOOD)
    # a vine creeping over the eaves
    for x0, y0, n in ((62, 30, 20), (14, 36, 12)):
        for i in range(n):
            x = x0 + int(round(math.sin(i * 0.55) * 2))
            put(im, x, y0 + i, VINE[1])
            if i % 3 == 0:
                s = 1 if i % 2 else -2
                rect(im, x + s, y0 + i, x + s + 1, y0 + i + 1, VINE[3])
                put(im, x + s, y0 + i, VINE[4])
    # ladder
    for x in (23, 30):
        strut(im, (x, 58), (x - 2, 76), WOOD)
    for y in (63, 68, 73):
        line(im, [(23, y), (28, y)], WOOD[4])
        line(im, [(23, y + 1), (28, y + 1)], OUT)
    lamp(im, 27, 43, 8)
    jar(im, rng, 59, 55, 7, 9)
    # goods on the ground
    vine_bundle(im, rng, 80, 72, 9, 5)
    vine_bundle(im, rng, 84, 63, 8, 5)
    jar(im, rng, 66, 77, 9, 12)
    jar(im, rng, 54, 77, 8, 10)
    vine_bundle(im, rng, 43, 73, 8, 4)
    sign(im, 1)
    under_shadow(im, 48, 76, 46, 3, (8, 30, 34))
    return im


def sack(im, rng, cx, base, w=12, h=14):
    y = base - h
    shape(im, rng, SACK[1:], grain=0.15,
          polys=[[(cx - 3, y + 4), (cx + 3, y + 4), (cx + w // 2, y + h // 2 + 1), (cx + w // 2 - 1, base),
                  (cx - w // 2 + 1, base), (cx - w // 2, y + h // 2 + 1)]])
    shape(im, rng, SACK[2:], polys=[[(cx - 4, y), (cx - 1, y + 1), (cx + 3, y), (cx + 2, y + 4), (cx - 2, y + 4)]])
    line(im, [(cx - 2, y + 4), (cx + 2, y + 4)], PADDED[2])
    for dx, dy in ((-1, h - 6), (0, h - 7), (1, h - 6), (0, h - 5)):
        put(im, cx + dx, y + dy, SALT[3])


def sirocco():
    rng = random.Random(2006)
    im = canvas(96, 80)
    for x in (14, 66):
        strut(im, (x, 21), (x, 54), WOOD)
    # shaded back: glass panes leaning on a rack
    shape(im, rng, WOOD[1:4], rects=[(20, 50, 62, 53)])
    for x in (22, 36, 50):
        shape(im, rng, GLASS[1:4], grain=0.02, form=0.9, polys=[[(x + 2, 32), (x + 13, 32), (x + 11, 51), (x, 51)]])
        line(im, [(x + 4, 36), (x + 9, 34)], GLASS[4])
        line(im, [(x + 3, 43), (x + 10, 36)], GLASS[4])
        line(im, [(x + 4, 45), (x + 7, 42)], GLASS[3])
    # striped canvas sail
    top = [(9, 22), (18, 11), (62, 11), (72, 22)]
    m = shape(im, rng, CANVAS_C[1:], grain=0.06, form=0.8, polys=[top + [(72, 26), (64, 30), (56, 26), (48, 30),
              (40, 26), (32, 30), (24, 26), (16, 30), (9, 26)]])
    for x, y in m:
        u = (x - 40) / (1.0 + (y - 8) * 0.045)
        if int(math.floor((u + 4) / 8)) % 2:
            c = CLOTH2[3] if x < 34 else CLOTH2[2]
            if y > 23:
                c = CLOTH2[1]
            put(im, x, y, c)
    line(im, [(10, 22), (71, 22)], CANVAS_C[4])
    line(im, [(10, 23), (71, 23)], CANVAS_C[0])
    for x in (18, 62):
        shape(im, rng, WOOD[2:], rects=[(x - 1, 7, x + 1, 10)])
    # front posts
    for x in (10, 71):
        strut(im, (x, 24), (x, 61), WOOD, 3)
    # salt pans seen from above
    for x0, x1, y0, y1, wet in ((19, 42, 56, 66, 0), (45, 68, 56, 66, 1), (22, 45, 67, 77, 2), (48, 69, 67, 77, 0)):
        shape(im, rng, WOOD[1:4], grain=0.1, rects=[(x0, y0, x1, y1)])
        rect(im, x0 + 2, y0 + 2, x1 - 2, y1 - 3, SALT[1])
        base = GLASS[2] if wet == 1 else SALT[2]
        rect(im, x0 + 2, y0 + 3, x1 - 2, y1 - 3, base)
        if wet == 1:
            for x, y in ((x0 + 5, y0 + 4), (x0 + 13, y0 + 6)):
                line(im, [(x, y), (x + 4, y)], GLASS[3])
            heap(im, rng, x1 - 7, y1 - 3, 4, 3, SALT[1:])
        else:
            for i in range(2 + (wet > 0)):
                n = 1 + (wet > 0)
                hx = x0 + 7 + i * ((x1 - x0 - 14) // n)
                by = y1 - 3
                shape(im, rng, SALT[2:], grain=0.04, form=0.7, outline=SALT[0],
                      polys=[[(hx - 4, by), (hx - 1, by - 5), (hx + 1, by - 5), (hx + 4, by)]])
            for _ in range(4):
                x = rng.randint(x0 + 3, x1 - 5)
                y = rng.randint(y0 + 3, y0 + 5)
                line(im, [(x, y), (x + 2, y)], SALT[3])
    # sacks
    sack(im, rng, 78, 66, 13, 16)
    sack(im, rng, 88, 70, 12, 15)
    sack(im, rng, 79, 77, 14, 15)
    lamp(im, 71, 36, 8)
    sign(im, 1)
    under_shadow(im, 48, 76, 46, 3, (52, 22, 74))
    return im


def depots():
    sheet = canvas(576, 80)
    for i, f in enumerate((marius, tycho, shackleton, kryos, verdance, sirocco)):
        sheet.paste(f(), (i * 96, 0))
    return sheet


# ---------------------------------------------------------------- freighter (64x64, base y=63)
def flame(im, rng, cx, top, bottom, half):
    n = bottom - top
    for layer, (k, c) in enumerate(((1.0, AMBER[1]), (0.74, AMBER[2]), (0.5, AMBER[3]), (0.26, AMBER[4]))):
        reach = n * (1.0 - layer * 0.17)
        for i in range(int(reach) + 1):
            t = i / max(1.0, reach)
            w = half * k * math.sin(0.9 + t * 2.2) * (1.0 - t * 0.35)
            j = rng.choice([-0.6, 0, 0.6]) if layer == 0 else 0
            for x in range(int(round(cx - w - j)), int(round(cx + w + j)) + 1):
                put(im, x, top + i, c)


def drone(frame):
    rng = random.Random(2100)
    im = canvas(64, 64)
    lift = 7 if frame == 2 else 0
    cx = 32

    def Y(y):
        return y - lift

    if frame:
        fr = random.Random(2150 + frame)
        glow(im, cx, Y(54) + 2, 11 if frame == 1 else 17, AMBER[2], 90)
        if frame == 1:
            flame(im, fr, cx, Y(53), 62, 6)
        else:
            flame(im, fr, cx, Y(53), 62, 9)
            for x, r in ((20, 4), (25, 3), (39, 3), (45, 4), (15, 2), (50, 2)):
                shape(im, fr, SNOW[:4], ellipses=[(x - r, 61 - r * 1.4, x + r, 62)], outline=None)
    # legs
    if frame < 2:
        for s in (-1, 1):
            strut(im, (cx + s * 10, 38), (cx + s * 22, 59), METAL, 3)
            strut(im, (cx + s * 9, 48), (cx + s * 18, 53), IRON, 2)
            shape(im, rng, IRON[2:], polys=[[(cx + s * 22 - 4, 62), (cx + s * 22 - 2, 59), (cx + s * 22 + 2, 59),
                                             (cx + s * 22 + 4, 62)]])
    # nozzle
    shape(im, rng, IRON[1:5], polys=[[(cx - 5, Y(46)), (cx + 5, Y(46)), (cx + 8, Y(53)), (cx - 8, Y(53))]])
    line(im, [(cx - 7, Y(52)), (cx + 7, Y(52))], ORANGE[2] if frame else IRON[1])
    # stubby hull
    hull = mask(64, 64, ellipses=[(cx - 13, Y(8), cx + 13, Y(32)), (cx - 13, Y(38), cx + 13, Y(48))],
                rects=[(cx - 13, Y(20), cx + 13, Y(43))])
    for x, y in hull:
        u = (x - (cx - 13)) / 26.0
        v = 0.98 - abs(u - 0.28) * 1.1 + rng.uniform(-0.03, 0.03)
        ramp = ORANGE if y < Y(18) else METAL
        put(im, x, y, ramp[max(0, min(len(ramp) - 1, int(v * len(ramp))))])
    outline_of(im, hull)
    for y, c in ((Y(18), OUT), (Y(40), METAL[1])):
        for x in range(cx - 13, cx + 14):
            if (x, y) in hull:
                put(im, x, y, c)
    for x in range(cx - 13, cx + 14):
        for y in range(Y(42), Y(45)):
            if (x, y) in hull:
                put(im, x, y, ORANGE[3] if x < cx - 2 else ORANGE[1])
    # sensor eye and antenna
    shape(im, rng, METAL[1:], ellipses=[(cx - 6, Y(21), cx + 6, Y(33))])
    shape(im, rng, GLASS[:3], ellipses=[(cx - 4, Y(23), cx + 4, Y(31))])
    rect(im, cx - 2, Y(24), cx - 1, Y(25), GLASS[4])
    strut(im, (cx, Y(7)), (cx, Y(3)), METAL, 1)
    put(im, cx, Y(2), AMBER[4])
    put(im, cx - 1, Y(2), AMBER[3])
    put(im, cx + 1, Y(2), AMBER[3])
    put(im, cx, Y(1), OUT)
    # crates strapped to both flanks
    for x, y, w, h in ((cx - 21, 30, 10, 13), (cx - 20, 20, 8, 9), (cx + 11, 26, 10, 12), (cx + 11, 39, 9, 8)):
        crate(im, rng, x, Y(y), w, h, WOOD, 3)
        mid = x + w // 2
        rect(im, mid, Y(y) + 1, mid + 1, Y(y) + h - 1, IRON[3])
    for y in (Y(36),):
        line(im, [(cx - 12, y), (cx + 11, y)], OUT, 3)
        line(im, [(cx - 12, y), (cx + 11, y)], IRON[4], 1)
        rect(im, cx - 2, y - 2, cx + 2, y + 2, OUT)
        rect(im, cx - 1, y - 1, cx + 1, y + 1, AMBER[3])
    if frame == 2:
        # folded legs tucked against the hull
        for s in (-1, 1):
            strut(im, (cx + s * 9, Y(41)), (cx + s * 12, Y(52)), METAL, 3)
            shape(im, rng, IRON[2:], rects=[(cx + s * 12 - 2, Y(52), cx + s * 12 + 2, Y(54))])
    else:
        under_shadow(im, cx, 61, 28, 2)
    return im


def freighter():
    sheet = canvas(192, 64)
    for f in range(3):
        sheet.paste(drone(f), (f * 64, 0))
    return sheet


# ---------------------------------------------------------------- ending painting (640x360)
BAYER = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
HORIZON = 206


def mix(a, b, t):
    return tuple(int(round(a[i] * (1 - t) + b[i] * t)) for i in range(3))


def gradient(stops, y):
    for (y0, c0), (y1, c1) in zip(stops, stops[1:]):
        if y <= y1:
            return mix(c0, c1, max(0.0, (y - y0) / float(y1 - y0)))
    return stops[-1][1]


def banded(stops, x, y, step=5):
    """Gradient with ordered dither between flat bands, so it reads as pixel art."""
    d = (BAYER[y % 4][x % 4] / 16.0 - 0.5) * step
    return gradient(stops, (int((y + d) // step)) * step)


SKY = [(0, (12, 14, 40)), (60, (20, 26, 62)), (115, (38, 46, 94)), (152, (76, 66, 120)), (176, (142, 88, 126)),
       (192, (206, 120, 112)), (206, (236, 162, 110))]
WATER = [(206, (116, 90, 124)), (216, (62, 66, 108)), (232, (32, 48, 88)), (252, (18, 32, 64)), (290, (11, 22, 48)),
         (360, (6, 12, 30))]


def addlight(im, cx, cy, rx, ry, c, strength, rings=7):
    """Stepped radial light on an opaque picture."""
    for y in range(max(0, int(cy - ry)), min(im.height, int(cy + ry) + 1)):
        for x in range(max(0, int(cx - rx)), min(im.width, int(cx + rx) + 1)):
            r = math.hypot((x - cx) / rx, (y - cy) / ry)
            if r >= 1:
                continue
            k = (1 - r) * rings + BAYER[y % 4][x % 4] / 16.0 - 0.5
            a = strength * (max(0, int(k + 0.5)) / float(rings)) ** 1.5
            blend(im, x, y, c, min(1.0, a))


def planet(im, cx, cy, r, ramp, band, rng, halo, ring=False):
    addlight(im, cx, cy, r * 2.4, r * 2.4, halo, 0.32)
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            dx, dy = (x - cx) / (r + 0.3), (y - cy) / (r + 0.3)
            rr = dx * dx + dy * dy
            if rr > 1:
                continue
            z = math.sqrt(1 - rr)
            v = -dx * 0.45 - dy * 0.5 + z * 0.62 + (BAYER[y % 4][x % 4] / 16.0 - 0.5) * 0.14
            c = ramp[max(0, min(len(ramp) - 1, int(v * len(ramp))))]
            s = math.sin((dy + dx * 0.35) * 8.0 + math.sin(dx * 5.0) * 1.3)
            if s > 0.5 and v > 0.2:
                c = band[max(0, min(len(band) - 1, int(v * len(band))))]
            put(im, x, y, c)


def moon(im, cx, cy, r, rng):
    addlight(im, cx, cy, r * 3.4, r * 3.4, (150, 160, 220), 0.34, 9)
    addlight(im, cx, cy, r * 1.6, r * 1.6, (236, 224, 214), 0.3, 6)
    ramp = pal("6c6c98", "928eb0", "bcb4c4", "e0d6cc", "f6eed4", "fffae6")
    maria = [(-0.28, -0.22, 0.3), (0.05, -0.45, 0.17), (0.22, 0.08, 0.26), (-0.42, 0.24, 0.17), (0.0, 0.4, 0.13),
             (0.5, -0.24, 0.1)]
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            dx, dy = (x - cx) / (r + 0.3), (y - cy) / (r + 0.3)
            rr = dx * dx + dy * dy
            if rr > 1:
                continue
            v = 0.8 - (dx * 0.28 + dy * 0.34) - rr * rr * 0.22
            for mx, my, mr in maria:
                wob = 1 + 0.25 * math.sin(math.atan2(dy - my, dx - mx) * 5 + mx * 9)
                if math.hypot(dx - mx, dy - my) < mr * wob:
                    v -= 0.17
            v += (BAYER[y % 4][x % 4] / 16.0 - 0.5) * 0.1
            put(im, x, y, ramp[max(0, min(5, int(v * 6)))])
    for _ in range(26):
        a, d = rng.uniform(0, 6.3), math.sqrt(rng.random()) * (r - 6)
        x, y = int(cx + math.cos(a) * d), int(cy + math.sin(a) * d)
        s = rng.choice([1, 1, 1, 2, 3])
        for dy in range(-s, s + 1):
            for dx in range(-s, s + 1):
                d2 = math.hypot(dx, dy)
                if d2 <= s + 0.3:
                    if dx + dy < 0:
                        blend(im, x + dx, y + dy, (120, 112, 148), 0.4)
                    elif d2 > s - 1:
                        blend(im, x + dx, y + dy, (255, 252, 232), 0.65)


def pine(im, cx, base, h, w, ramp, rng, rim=None):
    """A layered evergreen. ramp: shadow, mid, lit. The moon is to the right, so the lit side is right."""
    tiers = max(3, int(h / 11))
    pts_all = set()
    for i in range(tiers):
        t = i / float(tiers)
        ty = base - h + int(t * (h - 7))
        by = min(base - 4, ty + int(h / tiers) + 7)
        hw = max(3, int(w / 2.0 * (0.28 + 0.72 * (i + 1) / tiers)))
        poly = [(cx, ty), (cx + hw, by)]
        k = max(2, hw // 3)
        for j in range(1, k * 2):
            x = cx + hw - j * hw / k
            poly.append((x, by - (3 if j % 2 else 0) + rng.randint(-1, 1)))
        poly.append((cx - hw, by))
        m = mask(im.width, im.height, polys=[poly])
        for x, y in m:
            side = (x - cx) / float(hw + 1)
            c = ramp[1]
            if side < -0.12 + rng.uniform(-0.15, 0.15):
                c = ramp[0]
            elif side > 0.38 + rng.uniform(-0.25, 0.25):
                c = ramp[2]
            if (x, y + 2) not in m:
                c = ramp[0]
            put(im, x, y, c)
        if rim:
            for x, y in m:
                if (x + 1, y) not in m and x > cx and rng.random() < 0.8:
                    put(im, x, y, rim)
        pts_all |= m
    rect(im, cx - 1, base - 5, cx + 1, base, ramp[0][:3] + (255,))
    return pts_all


def hills(im, base_y, amp, c, seed, rim):
    rng = random.Random(seed)
    ph = [rng.uniform(0, 6.3) for _ in range(4)]
    for x in range(im.width):
        edge = 1.0 - 0.35 * math.exp(-((x - 440) / 130.0) ** 2)
        y = base_y - (math.sin(x * 0.011 + ph[0]) * 0.55 + math.sin(x * 0.027 + ph[1]) * 0.3 +
                      math.sin(x * 0.071 + ph[2]) * 0.15) * amp * edge
        y = int(y)
        for yy in range(y, HORIZON):
            put(im, x, yy, mix(c, (150, 100, 128), max(0.0, (yy - base_y) / float(HORIZON - base_y)) * 0.35))
        put(im, x, y, rim)


def window(im, x, y, w=15, h=17):
    rect(im, x - 2, y - 2, x + w + 1, y + h + 1, (28, 16, 34, 255))
    rect(im, x - 1, y - 1, x + w, y + h, (112, 66, 48, 255))
    rect(im, x, y, x + w - 1, y + h - 1, (255, 190, 80, 255))
    rect(im, x + 1, y + 1, x + w - 3, y + h - 6, (255, 220, 120, 255))
    rect(im, x + 2, y + 2, x + 5, y + 5, (255, 244, 180, 255))
    rect(im, x + w // 2, y, x + w // 2, y + h - 1, (112, 62, 40, 255))
    rect(im, x, y + h // 2, x + w - 1, y + h // 2, (112, 62, 40, 255))
    rect(im, x - 3, y + h + 2, x + w + 2, y + h + 3, (150, 94, 64, 255))
    rect(im, x - 3, y + h + 4, x + w + 2, y + h + 4, (28, 16, 34, 255))


def farmhouse(im, rng):
    ink = (22, 14, 34, 255)
    x0, x1, wall_top, base = 150, 250, 160, 200
    # chimney and smoke
    rect(im, 222, 112, 235, 140, ink)
    rect(im, 223, 113, 234, 139, (84, 66, 90, 255))
    rect(im, 231, 113, 234, 139, (124, 104, 132, 255))
    for y in range(117, 139, 5):
        rect(im, 223, y, 234, y, (60, 46, 72, 255))
    rect(im, 220, 109, 237, 113, ink)
    rect(im, 221, 110, 236, 112, (140, 118, 146, 255))
    for x, y, r, a in ((232, 103, 4, 0.5), (238, 95, 5, 0.4), (246, 88, 6, 0.3), (256, 83, 6, 0.18)):
        addlight(im, x, y, r * 1.5, r, (150, 140, 180), a * 1.3, 3)
    # walls
    rect(im, x0 - 1, wall_top, x1 + 1, base, ink)
    for y in range(wall_top, base):
        for x in range(x0, x1 + 1):
            c = (96, 56, 54) if (y - wall_top) % 6 else (60, 34, 46)
            if (y - wall_top) % 6 == 1:
                c = (120, 72, 60)
            if rng.random() < 0.04:
                c = mix(c, (50, 28, 40), 0.5)
            put(im, x, y, c)
    for x in (x0, x1 - 3):
        rect(im, x, wall_top, x + 3, base - 1, (72, 40, 46, 255))
        rect(im, x + 3, wall_top, x + 3, base - 1, (130, 84, 72, 255))
    rect(im, x0, wall_top, x1, wall_top + 4, (48, 26, 44, 255))
    rect(im, x0 - 3, base - 2, x1 + 3, base + 4, ink)
    for x in range(x0 - 2, x1 + 3):
        for y in range(base - 1, base + 4):
            put(im, x, y, (80, 70, 96) if (x + (y > base + 1) * 5) % 11 else (44, 36, 62))
        put(im, x, base - 1, (122, 106, 128))
    # roof: shingles in rows, moonlit right edge
    roof = mask(640, 360, polys=[[(x0 - 14, wall_top + 3), (x0 + 12, 122), (x1 - 12, 122), (x1 + 14, wall_top + 3)]])
    for x, y in roof:
        row = (y - 122) // 6
        c = (108, 46, 62)
        if (y - 122) % 6 == 5:
            c = (58, 24, 46)
        elif (x + row * 5) % 10 == 0:
            c = (74, 30, 50)
        elif (y - 122) % 6 == 0:
            c = (138, 62, 72)
        if x > 216 and (y - 122) % 6 != 5:
            c = mix(c, (150, 110, 160), 0.22)
        put(im, x, y, c)
    outline_of(im, roof, ink)
    for x, y in roof:
        if (x + 1, y) not in roof and x > 200:
            put(im, x, y, (196, 160, 196))
            put(im, x - 1, y, (150, 104, 146))
        if (x, y - 1) not in roof:
            put(im, x, y, (176, 120, 150))
    rect(im, x0 - 14, wall_top + 3, x1 + 14, wall_top + 5, ink)
    rect(im, x0 - 12, wall_top + 3, x1 + 12, wall_top + 3, (150, 88, 78, 255))
    # attic gable window
    gable = mask(640, 360, polys=[[(184, 142), (200, 126), (216, 142)]], rects=[(188, 142, 212, 156)])
    for x, y in gable:
        put(im, x, y, (92, 50, 54) if y % 5 else (60, 32, 44))
    outline_of(im, gable, ink)
    line(im, [(181, 144), (200, 125)], (150, 70, 78, 255), 3)
    line(im, [(200, 125), (219, 144)], (186, 124, 144, 255), 3)
    window(im, 194, 141, 12, 12)
    # front windows and door
    window(im, 160, 173)
    window(im, 224, 173)
    rect(im, 190, 170, 210, base, ink)
    rect(im, 192, 172, 208, base - 1, (110, 60, 46, 255))
    for x in (196, 200, 204):
        rect(im, x, 173, x, base - 1, (72, 36, 40, 255))
    rect(im, 192, 172, 208, 172, (170, 104, 66, 255))
    put(im, 205, 187, (255, 210, 110, 255))
    rect(im, 187, base, 213, base + 3, (140, 100, 84, 255))
    rect(im, 187, base + 4, 213, base + 5, ink)
    # warm spill, then the brass lantern by the door
    addlight(im, 216, 178, 40, 34, (255, 170, 70), 0.62, 6)
    addlight(im, 167, 182, 20, 22, (255, 170, 70), 0.3, 4)
    addlight(im, 210, 204, 44, 9, (255, 170, 80), 0.4, 4)
    cols = {"o": ink, "b": (214, 150, 50), "h": (255, 214, 110), "d": (128, 80, 36), "y": (255, 232, 140),
            "w": (255, 253, 224)}
    for j, row in enumerate(LANTERN):
        for i, ch in enumerate(row):
            if ch in cols:
                put(im, 212 + i, 171 + j, cols[ch])


LANTERN = [
    "ooooooo....",
    "ooooooo....",
    "....obo....",
    "....o.o....",
    "....obo....",
    "...ohbdo...",
    "..ohhbbdo..",
    ".ooooooooo.",
    "..obywydo..",
    "..obwwwdo..",
    "..obwwwdo..",
    "..obywydo..",
    "..obyyydo..",
    ".ohbbbbbdo.",
    "..oodddoo..",
    "....ooo....",
]


def rocket_and_pad(im, rng):
    ink = (22, 14, 36, 255)
    cx, base = 316, 190
    # gantry
    for x in (332, 343):
        rect(im, x - 1, 108, x + 1, base, ink)
        rect(im, x, 109, x, base, (86, 84, 124, 255))
    for y in range(112, base - 6, 10):
        line(im, [(332, y), (343, y + 9)], (70, 66, 104, 255))
        line(im, [(343, y), (332, y + 9)], (52, 46, 82, 255))
        line(im, [(332, y), (343, y)], (100, 98, 140, 255))
    rect(im, 323, 126, 332, 128, (100, 98, 140, 255))
    rect(im, 323, 129, 332, 129, ink)
    put(im, 343, 106, (255, 90, 90, 255))
    put(im, 343, 107, (200, 50, 70, 255))
    addlight(im, 343, 106, 6, 6, (255, 80, 80), 0.7, 3)
    # fins
    for s, c in ((-1, (112, 40, 66)), (1, (216, 100, 92))):
        fin = mask(640, 360, polys=[[(cx + s * 8, 158), (cx + s * 20, 178), (cx + s * 20, 188), (cx + s * 8, 180)]])
        for x, y in fin:
            put(im, x, y, c)
        outline_of(im, fin, ink)
    # hull
    hull = mask(640, 360, ellipses=[(cx - 11, 94, cx + 11, 150)], rects=[(cx - 11, 122, cx + 11, 180)])
    for x, y in hull:
        u = (x - cx + 11) / 22.0
        v = 0.15 + u * 0.95 - max(0, u - 0.88) * 2.2 + (BAYER[y % 4][x % 4] / 16.0 - 0.5) * 0.12
        red = y < 112 or 160 <= y <= 163
        ramp = pal("5a2246", "8a3252", "bc4c5c", "e87c6c") if red else pal("4a4678", "72709c", "a8a4be", "e4dcd8")
        put(im, x, y, ramp[max(0, min(3, int(v * 4)))])
    outline_of(im, hull, ink)
    rect(im, cx - 10, 112, cx + 10, 112, ink)
    rect(im, cx - 10, 145, cx + 10, 145, (74, 70, 112, 255))
    for y, r in ((126, 5),):
        for yy in range(y - r, y + r + 1):
            for xx in range(cx - r, cx + r + 1):
                d = math.hypot(xx - cx, yy - y)
                if d <= r + 0.3:
                    put(im, xx, yy, ink if d > r - 0.8 else (170, 160, 180) if d > r - 2 else (50, 90, 140))
        put(im, cx - 1, y - 2, (190, 230, 250))
        put(im, cx - 2, y - 1, (190, 230, 250))
    rect(im, cx - 1, 164, cx + 1, 184, (150, 50, 70, 255))
    rect(im, cx - 7, 181, cx + 7, 186, ink)
    rect(im, cx - 5, 182, cx + 5, 185, (80, 74, 110, 255))
    # pad deck
    rect(im, 288, base - 3, 354, base + 12, ink)
    rect(im, 290, base - 2, 352, base + 1, (110, 102, 136, 255))
    for x in range(290, 353):
        for y in range(base + 2, base + 6):
            put(im, x, y, (190, 140, 70) if ((x + y) // 5) % 2 else (40, 30, 52))
    rect(im, 290, base + 6, 352, base + 11, (58, 50, 82, 255))
    for x in (296, 316, 336):
        put(im, x, base - 1, (150, 230, 230, 255))
        addlight(im, x, base - 1, 5, 4, (120, 220, 230), 0.6, 3)


FIGURE = [
    "......oooo......",
    "....oohhhHo.....",
    "...ohhhhHHsso...",
    "...ohhhHsseSso..",
    "...ohhhsssSbbo..",
    "...ohhsbbbbbBo..",
    "....ohbbbbbBo...",
    "....oGbbbBoo....",
    "...oGgggLLo.....",
    "..oGggggLLLo....",
    "..oGgggGgLLo....",
    "..oGgGgggLLoo...",
    "..oGgGGggLLsso..",
    "..oGggGGGGossSo.",
    "..osGgggggooooo.",
    "..oSTTTTTTTTTTto",
    "..ottTTTTTTTTTto",
    "...ooooooooTTTto",
    "..........otTTo.",
    "..........otTTo.",
    "..........oKKKo.",
    "..........oKkkKo",
    "...........oooo.",
]


def dock_and_figure(im, rng):
    ink = (20, 12, 30, 255)
    x0, x1, y = 262, 392, 218
    for x in (274, 304, 336, 366, 386):
        rect(im, x - 3, y + 6, x + 3, y + 22, ink)
        rect(im, x - 2, y + 7, x - 1, y + 21, (62, 34, 44, 255))
        rect(im, x, y + 7, x + 2, y + 21, (94, 56, 60, 255))
        for k in range(3):
            line(im, [(x - 6 + k, y + 23 + k * 3), (x + 5 - k, y + 23 + k * 3)], (38, 30, 54, 255))
    # shore ramp and deck
    rect(im, x0 - 1, y - 3, x1 + 1, y + 8, ink)
    rect(im, x0, y - 2, x1, y + 2, (150, 96, 74, 255))
    rect(im, x0, y - 2, x1, y - 2, (200, 148, 116, 255))
    rect(im, x0, y + 3, x1, y + 7, (92, 52, 52, 255))
    rect(im, x0, y + 3, x1, y + 3, (56, 30, 42, 255))
    for x in range(x0 + 9, x1, 10):
        rect(im, x, y - 1, x, y + 2, (84, 48, 52, 255))
        put(im, x + 1, y - 1, (190, 136, 104))
        put(im, x - 3, y + 5, (140, 100, 90))
    # mooring posts with a sagging rope
    posts = (272, 302, 334)
    for x in posts:
        rect(im, x - 2, y - 16, x + 2, y - 2, ink)
        rect(im, x - 1, y - 15, x - 1, y - 3, (96, 58, 58, 255))
        rect(im, x, y - 15, x + 1, y - 3, (140, 94, 82, 255))
        rect(im, x - 1, y - 15, x + 1, y - 15, (206, 160, 130, 255))
    for a, b in zip(posts, posts[1:]):
        for x in range(a + 2, b - 1):
            t = (x - a) / float(b - a)
            put(im, x, int(round(y - 12 + math.sin(t * math.pi) * 4)), (166, 126, 90))
    # the seated figure, near the end of the dock, looking up at the moon
    cols = {"o": (18, 10, 28), "h": (78, 42, 36), "H": (128, 74, 48), "s": (214, 146, 110), "S": (248, 190, 146),
            "e": (34, 18, 30), "b": (116, 64, 40), "B": (176, 110, 62), "g": (62, 120, 66), "G": (38, 80, 62),
            "L": (112, 172, 96), "T": (70, 70, 118), "t": (118, 124, 172), "K": (74, 44, 44), "k": (122, 78, 62)}
    fx, fy = 368, y - 17
    for j, row in enumerate(FIGURE):
        for i, ch in enumerate(row):
            if ch in cols:
                put(im, fx + i, fy + j, cols[ch])
    # a little mug beside them
    rect(im, 359, y - 7, 365, y - 2, ink)
    rect(im, 360, y - 6, 363, y - 3, (196, 190, 200, 255))
    rect(im, 360, y - 6, 363, y - 6, (240, 236, 232, 255))


def shore(im, rng):
    """The far bank: grass, mossy stones and the path from the door to the dock."""
    for x in range(640):
        top = 196 + int(round(math.sin(x * 0.031) * 2 + math.sin(x * 0.097) * 1.2))
        bottom = HORIZON + 4 + int(round(math.sin(x * 0.043 + 2) * 2 + 3.5 * math.exp(-((x - 220) / 90.0) ** 2) * 2))
        for y in range(top, bottom):
            t = (y - top) / float(max(1, bottom - top))
            c = mix((46, 70, 70), (24, 40, 54), t)
            if y == top:
                c = (74, 104, 90)
            put(im, x, y, c)
    for _ in range(520):
        x, y = rng.randint(0, 637), rng.randint(198, 207)
        c = rng.choice([(70, 100, 78), (34, 54, 62), (92, 116, 80), (30, 48, 58)])
        put(im, x, y, c)
        put(im, x, y - 1, c)
        put(im, x + 1, y, c)
    for i in range(30):
        t = i / 29.0
        x, y = int(200 + t * 68), int(205 + math.sin(t * 2.4) * 8 + t * 6)
        rect(im, x - 4, y, x + 3, y + 2, (122, 84, 76, 255))
        put(im, x - 2, y, (160, 112, 90))
    x = 2
    while x < 640:
        w = rng.randint(7, 15)
        yb = HORIZON + 7 + int(round(math.sin(x * 0.043 + 2) * 2 + 7 * math.exp(-((x - 220) / 90.0) ** 2)))
        m = mask(640, 360, ellipses=[(x, yb - w // 2 - 1, x + w, yb + 1)])
        for px, py in m:
            c = (56, 58, 84)
            if (px, py - 2) not in m or (px + 2, py) not in m:
                c = (100, 98, 126)
            if (px, py + 2) not in m:
                c = (32, 34, 58)
            if py < yb - w // 3 and px < x + w * 0.55:
                c = (52, 86, 70)
            put(im, px, py, c)
        outline_of(im, m, (18, 18, 36, 255))
        x += w + rng.randint(0, 9)


def reflect(im, rng):
    """Water: banded gradient, a squashed dim mirror of the far bank, then light paths and ripple dashes."""
    scene = im.copy()
    for y in range(HORIZON + 8, 360):
        d = y - (HORIZON + 8)
        for x in range(640):
            c = banded(WATER, x, y)
            sy = int(HORIZON + 6 - d * 1.35)
            wob = int(round(math.sin(y * 0.9) * min(3.0, d * 0.08) + math.sin(y * 0.37 + x * 0.05) * 1.2))
            if 90 < sy < HORIZON + 6:
                s = scene.getpixel((max(0, min(639, x + wob)), sy))
                a = max(0.0, 0.52 - d * 0.0063)
                c = mix(c, mix(s[:3], (14, 26, 58), 0.3), a)
            put(im, x, y, c)


def light_path(im, rng, cx, y0, y1, half, c, strength):
    y = y0
    while y < y1:
        t = (y - y0) / float(y1 - y0)
        a = strength * (1 - t * 0.7)
        if y > 250:
            a *= 0.55
        w = max(2, int(half * (0.45 + t * 0.75)))
        for _ in range(rng.randint(1, 3)):
            x = cx + int(rng.gauss(0, w * 0.45))
            n = rng.randint(2, max(3, w))
            for i in range(-(n // 2), n // 2 + 1):
                blend(im, x + i, y, c, a * (1.0 - abs(i) / (n / 2.0 + 1.5)))
        y += rng.choice([2, 3, 3])


def ripples(im, rng):
    for _ in range(230):
        y = int(HORIZON + 10 + (rng.random() ** 1.4) * 146)
        x = rng.randint(0, 630)
        n = rng.randint(3, 11)
        a = max(0.1, 0.42 - (y - 210) * 0.0025)
        for i in range(n):
            blend(im, x + i, y, (112, 140, 190), a * (0.5 if i in (0, n - 1) else 1.0))


def ending():
    rng = random.Random(2200)
    im = Image.new("RGBA", (640, 360), (0, 0, 0, 255))
    for y in range(360):
        for x in range(640):
            put(im, x, y, banded(SKY if y < HORIZON else WATER, x, y, 6 if y < HORIZON else 5))
    # a faint star river and stars
    for _ in range(26):
        x = rng.randint(0, 420)
        addlight(im, x, int(130 - x * 0.27 + rng.gauss(0, 10)), rng.randint(18, 40), rng.randint(8, 16),
                 (90, 80, 150), 0.14, 4)
    for _ in range(430):
        x, y = rng.randint(0, 639), int(rng.random() ** 1.5 * 170)
        calm = 0.45 if 200 < x < 440 and y < 70 else 1.0
        b = rng.uniform(0.2, 0.75) * calm * (1.0 - y / 230.0)
        blend(im, x, y, (225, 232, 255), b)
    for x, y in ((38, 22), (142, 38), (214, 16), (404, 30), (450, 118), (604, 36), (618, 96), (28, 104), (372, 72)):
        put(im, x, y, (255, 250, 232))
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            blend(im, x + dx, y + dy, (220, 226, 255), 0.6)
            blend(im, x + dx * 2, y + dy * 2, (220, 226, 255), 0.25)
    moon(im, 500, 66, 36, rng)
    planet(im, 90, 58, 13, pal("2a1c48", "36406a", "34705c", "4ca066", "98d878"),
           pal("341c52", "603078", "8c46a0", "bc74c8"), rng, (110, 170, 150))
    planet(im, 163, 97, 7, pal("1e305e", "34609a", "58a0cc", "9cd8ee", "e8fcff"),
           pal("3470a8", "7cc0e0", "d0f4fc"), rng, (120, 190, 240))
    planet(im, 585, 125, 9, pal("48203e", "8a3a3a", "c8662e", "f09a40", "ffd47c"),
           pal("7a3038", "b45434", "e48c48"), rng, (240, 150, 80))
    # thin evening cloud streaks near the horizon
    for x, y, n in ((20, 158, 120), (70, 163, 60), (420, 150, 130), (470, 155, 70), (520, 178, 110), (300, 182, 70)):
        for i in range(n):
            k = math.sin(i / float(n) * math.pi)
            for dy in range(int(k * 3) + 1):
                blend(im, x + i, y - dy, (222, 130, 128) if dy == 0 else (96, 66, 118), 0.55 * k + 0.15)
    hills(im, 168, 24, (46, 46, 92), 31, (88, 72, 122, 255))
    hills(im, 188, 14, (30, 38, 74), 47, (62, 62, 104, 255))
    # distant tree line
    for x in range(-6, 650, 9):
        h = rng.randint(18, 34)
        if 255 < x < 375:
            h = rng.randint(9, 16)
        pine(im, x + rng.randint(-3, 3), 200, h, h // 2 + 3, pal("141e40", "1a2a4a", "253a56"), rng)
    rocket_and_pad(im, rng)
    # middle pines, taller toward the edges
    mid = pal("0e1a32", "152c40", "214450")
    for x, h in ((16, 82), (44, 104), (72, 70), (98, 92), (124, 64), (142, 46), (262, 50), (364, 48), (384, 66),
                 (410, 56), (436, 84), (462, 62), (492, 74), (520, 52), (548, 90), (580, 70), (604, 108), (630, 84)):
        pine(im, x, 202, h, int(h * 0.48), mid, rng, rim=(62, 94, 112))
    bank = canvas(640, 360)
    shore(bank, rng)
    im.alpha_composite(bank)
    # near pines on the far bank
    near = pal("081022", "0e1e30", "193440")
    for x, h in ((-2, 130), (30, 78), (58, 56), (118, 98), (452, 40), (566, 58), (612, 132), (642, 100)):
        pine(im, x, 206, h, int(h * 0.46), near, rng, rim=(54, 86, 108))
    for x, w in ((136, 18), (256, 14), (276, 10), (420, 20), (532, 16), (82, 22)):
        for dx, r in ((-w // 2, w // 3), (w // 3, w // 3 + 1), (0, w // 2)):
            m = mask(640, 360, ellipses=[(x + dx - r, 203 - r, x + dx + r, 203 + r // 2)])
            for px, py in m:
                c = (34, 62, 60) if (px + 2, py - 2) not in m else (22, 42, 50)
                put(im, px, py, c)
    farmhouse(im, rng)
    # mirror the far side into the water, then lay the waterline stones back on top
    reflect(im, rng)
    im.alpha_composite(bank.crop((0, HORIZON + 8, 640, 360)), (0, HORIZON + 8))
    # reflections of the sky: squashed so they sit in view
    light_path(im, rng, 500, 214, 292, 34, (240, 228, 200), 0.85)
    for cx, cy, r, c in ((500, 250, 15, (222, 214, 206)), (90, 254, 6, (110, 178, 128)),
                         (163, 240, 4, (140, 206, 240)), (585, 232, 4, (236, 146, 78))):
        for dy in range(-r // 2 - 1, r // 2 + 2):
            if dy % 3 == 2:
                continue
            w = int(math.sqrt(max(0.0, 1 - (dy / (r / 2.0 + 1.2)) ** 2)) * r)
            shift = rng.randint(-3, 3)
            for x in range(-w, w + 1):
                blend(im, cx + x + shift, cy + dy, c, 0.62 - abs(x) / (w + 1.0) * 0.3)
        light_path(im, rng, cx, cy - 14, cy + 20, r + 2, c, 0.45)
    for cx, half, y1, s in ((167, 9, 262, 0.75), (231, 9, 270, 0.8), (217, 6, 280, 0.85), (199, 5, 244, 0.5),
                            (316, 8, 240, 0.25)):
        light_path(im, rng, cx, 218, y1, half, (255, 180, 84), s)
    ripples(im, rng)
    dock_and_figure(im, rng)
    # reeds and lily pads in the near corners
    for x0, x1, n in ((0, 66, 46), (576, 640, 46)):
        for _ in range(n):
            x = rng.randint(x0, x1 - 1)
            edge = 1.0 - abs(x - (x0 if x0 == 0 else x1)) / 70.0
            h = int(14 + 42 * max(0.0, edge) * rng.uniform(0.5, 1.0))
            lean = rng.uniform(-0.25, 0.25)
            c = rng.choice([(6, 14, 26), (10, 22, 34), (16, 32, 42)])
            for i in range(h):
                put(im, int(x + lean * i * i / h), 359 - i, c)
            if rng.random() < 0.2:
                tx = int(x + lean * h)
                rect(im, tx - 1, 359 - h - 6, tx, 359 - h, (34, 24, 38, 255))
    for x, y, r in ((88, 330, 11), (108, 342, 8), (548, 336, 10), (530, 348, 7)):
        m = mask(640, 360, ellipses=[(x - r, y - r // 3, x + r, y + r // 3)],)
        m -= mask(640, 360, polys=[[(x, y), (x + r + 1, y - 3), (x + r + 1, y + 1)]])
        for px, py in m:
            put(im, px, py, (30, 60, 62) if (px, py - 1) not in m else (18, 40, 50))
        outline_of(im, m, (6, 12, 28, 255))
    # fireflies
    for x, y in ((136, 192), (122, 178), (264, 190), (284, 210), (246, 196), (402, 194), (140, 214)):
        addlight(im, x, y, 4, 4, (220, 240, 120), 0.6, 3)
        put(im, x, y, (250, 255, 190))
    return im.convert("RGB")


def main():
    for name, im in (("freight_depot", depots()), ("freighter", freighter()), ("ending", ending())):
        path = os.path.join(DEST, name + ".png")
        im.save(path)
        print("wrote", path, im.size)


if __name__ == "__main__":
    main()
