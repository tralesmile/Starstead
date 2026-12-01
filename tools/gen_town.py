#!/usr/bin/env python3
"""Town sprites (original, CC0): house, barn, workshop, car, skid. Deterministic.
Same palette/style as gen_stall.py / gen_build.py: 1px dark outline, top-left light.
Building bottom row = ground line (door base on the last row)."""
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPR = os.path.join(ROOT, "assets", "sprites")
OUT = (42, 26, 16)
WOOD = [(110, 70, 38), (138, 90, 52), (166, 112, 63), (190, 132, 76)]
DOOR = [(88, 48, 32), (118, 64, 40), (148, 86, 52), (176, 112, 70)]
GLOW = [(214, 150, 50), (248, 206, 96), (255, 238, 160)]
STONE = [(96, 94, 88), (128, 126, 118), (160, 156, 146)]


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def new(w, h):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def save(im, name):
    im.save(os.path.join(SPR, name))
    print("wrote", name, im.size)


def planks(d, x0, y0, x1, y1, pal, rng, pw=8):
    d.rectangle([x0, y0, x1, y1], fill=pal[1])
    for px in range(x0, x1 + 1, pw):
        e = min(px + pw - 1, x1)
        base = shade(pal[1], rng.uniform(0.93, 1.07))
        d.rectangle([px, y0, e, y1], fill=base)
        d.line([px, y0, px, y1], fill=shade(base, 1.15))
        d.line([e, y0, e, y1], fill=shade(pal[0], 0.95))
        for _ in range(3):
            gx = px + rng.randrange(2, max(3, pw - 2)); gy = rng.randrange(y0 + 2, max(y0 + 3, y1 - 8))
            d.line([gx, gy, gx, gy + rng.randrange(3, 8)], fill=shade(base, rng.choice((0.88, 1.1))))


def shingle_roof(d, poly_top, x0, x1, y0, y1, pal, rng, row_h=6, sw=7):
    """Fill rect with staggered shingle rows (3/4 view: lit upper rows, darker lower edge)."""
    d.rectangle([x0, y0, x1, y1], fill=pal[1])
    r = 0
    for y in range(y0, y1, row_h):
        off = (r % 2) * (sw // 2)
        for x in range(x0 - off, x1 + 1, sw):
            a, b = max(x0, x), min(x1, x + sw - 1)
            if a > b:
                continue
            c = shade(pal[1], rng.uniform(0.9, 1.1))
            d.rectangle([a, y, b, min(y1, y + row_h - 1)], fill=c)
            d.line([a, y, b, y], fill=shade(c, 1.2))
            d.line([b, y, b, min(y1, y + row_h - 1)], fill=shade(pal[0], 0.9))
            d.line([a, min(y1, y + row_h - 1), b, min(y1, y + row_h - 1)], fill=shade(pal[0], 0.85))
        r += 1


def window(d, x, y, w, h, glow=True):
    d.rectangle([x - 2, y - 2, x + w + 1, y + h + 1], fill=WOOD[3], outline=OUT)   # frame
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=GLOW[1] if glow else (90, 120, 150))
    d.rectangle([x, y, x + w // 2 - 1, y + h // 2 - 1], fill=GLOW[2])              # bright corner
    d.line([x + w // 2, y, x + w // 2, y + h - 1], fill=WOOD[1])                   # mullions
    d.line([x, y + h // 2, x + w - 1, y + h // 2], fill=WOOD[1])
    d.line([x - 3, y + h + 2, x + w + 2, y + h + 2], fill=OUT)                     # sill shadow
    d.rectangle([x - 3, y + h + 2, x + w + 2, y + h + 3], fill=WOOD[2], outline=OUT)


def ground_shadow(im, x0, x1, y):
    """soft contact shadow hugging the base, drawn first so it sits under the walls"""
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0)); sd = ImageDraw.Draw(sh)
    sd.rectangle([x0, y - 2, x1, y], fill=(0, 0, 0, 60))
    im.alpha_composite(sh)


def stone_base(d, x0, x1, y0, y1, rng):
    d.rectangle([x0, y0, x1, y1], fill=STONE[1], outline=OUT)
    x = x0 + 1
    while x < x1:
        w = rng.randrange(6, 11); e = min(x + w, x1 - 1)
        c = shade(STONE[1], rng.uniform(0.92, 1.08))
        d.rectangle([x, y0 + 1, e, y1 - 1], fill=c)
        d.line([x, y0 + 1, e, y0 + 1], fill=STONE[2])
        d.line([e, y0 + 1, e, y1 - 1], fill=STONE[0])
        x = e + 1


def house():
    rng = random.Random(21)
    W, H = 96, 96
    im, d = new(W, H)
    RED = [(112, 52, 44), (150, 72, 56), (184, 98, 70)]   # warm clay shingles
    # roof (seen 3/4 from above): big sloped mass
    top = 2
    shingle_roof(d, None, 4, 91, top + 8, 50, RED, rng)
    # ridge cap + trapezoid silhouette via corner cuts
    d.rectangle([4, top + 8, 91, 50], outline=OUT)
    d.polygon([(4, top + 8), (20, top), (75, top), (91, top + 8)], fill=RED[2], outline=OUT)
    d.line([21, top + 1, 74, top + 1], fill=shade(RED[2], 1.15))
    for x in range(22, 75, 5):
        d.line([x, top + 2, x, top + 6], fill=RED[1])
    d.line([5, 50, 90, 50], fill=OUT)
    # eave shadow on wall
    # front wall
    wy0, wy1 = 51, 95
    planks(d, 7, wy0, 88, wy1, WOOD, rng)
    d.rectangle([7, wy0, 88, wy1], outline=OUT)
    d.rectangle([8, wy0 + 1, 87, wy0 + 4], fill=shade(WOOD[0], 0.7))     # eave shadow
    # stone footing
    stone_base(d, 5, 90, 90, 95, rng)
    # windows with warm glow
    window(d, 18, 64, 12, 12)
    window(d, 66, 64, 12, 12)
    # door, bottom centre (x 41..54)
    d.rectangle([40, 66, 55, 95], fill=DOOR[1], outline=OUT)
    for x in (42, 47, 52):
        d.line([x, 67, x, 94], fill=DOOR[2])
        d.line([x + 2, 67, x + 2, 94], fill=DOOR[0])
    d.rectangle([40, 64, 55, 66], fill=WOOD[3], outline=OUT)             # lintel
    d.rectangle([44, 70, 51, 76], fill=GLOW[1], outline=OUT)             # door window
    d.rectangle([44, 70, 47, 72], fill=GLOW[2])
    d.point([52, 84], fill=(232, 190, 60)); d.point([52, 85], fill=(232, 190, 60))  # knob
    d.rectangle([38, 93, 57, 95], fill=STONE[2], outline=OUT)            # step
    # chimney
    d.rectangle([68, 0, 80, 14], fill=STONE[1], outline=OUT)
    d.line([69, 1, 69, 13], fill=STONE[2]); d.line([79, 1, 79, 13], fill=STONE[0])
    d.rectangle([67, 0, 81, 2], fill=STONE[2], outline=OUT)
    save(im, "house.png")


def barn_shingles(w, h, y0, y1, pal, rng, row_h):
    """Roof texture that reads as laid shingles: strong unbroken horizontal courses (lit butt edge, dark
    shadow line), with only short faint joints so nothing lines up into upright stakes."""
    tex, td = new(w, h)
    for r, y in enumerate(range(y0, y1, row_h)):
        b = y + row_h - 1
        td.rectangle([0, y, w - 1, b], fill=pal[1])
        x = -rng.randrange(0, 9)
        while x < w:
            sw = rng.randrange(7, 12)
            c = shade(pal[1], rng.uniform(0.94, 1.07))
            td.rectangle([x, y, x + sw - 1, b], fill=c)
            x += sw
        td.line([0, b - 1, w - 1, b - 1], fill=pal[2])                  # lit butt edge
        td.line([0, b, w - 1, b], fill=pal[0])                          # course shadow
        x = (r % 2) * 4 + rng.randrange(0, 3)
        while x < w:                                                    # staggered notches cut each course into shingles
            td.line([x, b - 2, x, b - 1], fill=shade(pal[1], 0.7))
            td.point([x + 1, b - 1], fill=shade(pal[2], 1.1))
            x += rng.randrange(7, 11)
    return tex


def clip_paste(im, tex, poly):
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    im.paste(tex, (0, 0), Image.composite(tex.getchannel("A"), mask.point(lambda _: 0), mask))


def barn():
    rng = random.Random(33)
    W, H = 128, 96
    im, d = new(W, H)
    BARN = [(104, 46, 30), (142, 68, 42), (164, 84, 50), (188, 106, 62)]   # warm red-stained timber
    TRIM = (230, 212, 172)
    TRIM_D = (176, 152, 116)
    UP = [(112, 70, 42), (170, 116, 68), (204, 150, 90)]     # upper slope faces the sky: lit cedar
    LOW = [(76, 46, 32), (124, 82, 52), (156, 108, 68)]      # steep lower slope: darker

    # front wall, low-contrast vertical boards (the roof carries the horizontal lines)
    d.rectangle([6, 43, 121, 95], fill=BARN[1])
    for px in range(6, 122, 8):
        c = shade(BARN[1], rng.uniform(0.96, 1.05))
        d.rectangle([px, 43, min(px + 7, 121), 95], fill=c)
        d.line([px, 43, px, 95], fill=shade(c, 0.82))
        d.line([px + 1, 43, px + 1, 95], fill=shade(c, 1.1))
        gy = rng.randrange(55, 84)
        if px + 4 < 120:
            d.line([px + 4, gy, px + 4, gy + rng.randrange(2, 5)], fill=shade(c, 0.9))
    d.rectangle([6, 43, 121, 95], outline=OUT)

    # gambrel roof, two pitches with a clear break between them
    upper = [(10, 21), (23, 5), (104, 5), (117, 21)]
    lower = [(2, 41), (10, 22), (117, 22), (125, 41)]
    for poly, pal, y0, y1, rh in ((upper, UP, 5, 22, 4), (lower, LOW, 22, 42, 5)):
        clip_paste(im, barn_shingles(W, H, y0, y1, pal, rng, rh), poly)
        d.polygon(poly, outline=OUT)
    d.line([24, 6, 12, 20], fill=UP[2])                       # lit left verge
    d.line([103, 6, 115, 20], fill=UP[0])
    d.line([10, 23, 3, 40], fill=LOW[2])
    d.line([117, 23, 124, 40], fill=LOW[0])
    d.line([11, 21, 116, 21], fill=(224, 174, 108))           # highlight where the pitches break
    d.line([10, 22, 117, 22], fill=OUT)
    d.rectangle([21, 2, 106, 6], fill=UP[1], outline=OUT)     # ridge cap
    d.line([22, 3, 105, 3], fill=(238, 196, 128))
    d.line([22, 4, 105, 4], fill=UP[2])
    # eaves: fascia board, then the shadow they throw on the wall
    d.rectangle([2, 41, 125, 44], fill=LOW[1], outline=OUT)
    d.line([3, 42, 124, 42], fill=(188, 138, 88))
    d.rectangle([7, 45, 120, 48], fill=shade(BARN[0], 0.62))
    d.rectangle([7, 49, 120, 50], fill=shade(BARN[0], 0.88))
    # corner posts
    for x in (6, 118):
        d.rectangle([x, 45, x + 3, 95], fill=TRIM, outline=OUT)
        d.rectangle([x + 1, 45, x + 2, 49], fill=TRIM_D)

    # front gable (the barn profile) standing proud of the roof, holding the hayloft
    gable = [(38, 49), (38, 31), (47, 19), (63, 11), (64, 11), (80, 19), (89, 31), (89, 49)]
    d.polygon([(90, 31), (95, 36), (95, 41), (90, 41)], fill=shade(LOW[0], 0.8))   # its shadow falls south-east
    d.line([(81, 18), (92, 31)], fill=shade(UP[0], 0.8), width=3)
    # bargeboard: stacked fills of the same profile, each dropped a little lower, give clean unbroken bands
    edge = gable[1:-1]
    for dy, col in ((-2, OUT), (-1, (196, 146, 94)), (0, LOW[1]), (1, TRIM), (3, TRIM_D), (4, OUT)):
        band = [(37, 49)] + [(37, edge[0][1] + dy)] + [(x, y + dy) for x, y in edge] + [(90, edge[-1][1] + dy), (90, 49)]
        d.polygon(band, fill=col)
    gtex, gd = new(W, H)
    gd.rectangle([38, 11, 89, 49], fill=BARN[2])
    for y in range(17, 50, 4):                                 # horizontal clapboards in the gable
        gd.line([38, y, 89, y], fill=BARN[1])
        gd.line([38, y + 1, 89, y + 1], fill=BARN[3])
    clip_paste(im, gtex, [(39, 49)] + [(max(39, min(88, x)), y + 5) for x, y in edge] + [(88, 49)])
    d.line([37, 31, 37, 49], fill=OUT); d.line([90, 31, 90, 49], fill=OUT)
    d.line([38, 49, 89, 49], fill=OUT)
    # hoist beam and hayloft opening with hay
    d.rectangle([61, 20, 66, 25], fill=WOOD[1], outline=OUT)
    d.line([62, 21, 65, 21], fill=WOOD[3])
    d.rectangle([52, 27, 75, 47], fill=TRIM, outline=OUT)
    d.rectangle([54, 29, 73, 45], fill=(44, 26, 18), outline=OUT)
    HAY = [(168, 122, 48), (206, 164, 66), (234, 200, 100)]
    d.polygon([(55, 44), (55, 40), (59, 37), (63, 39), (68, 36), (72, 40), (72, 44)], fill=HAY[1])
    for x, y in ((57, 40), (61, 41), (66, 38), (69, 41), (64, 43)):
        d.line([x, y, x + 2, y - 1], fill=HAY[2])
        d.point([x + 1, y + 2], fill=HAY[0])
    d.line([55, 44, 72, 44], fill=HAY[0])
    d.rectangle([50, 46, 77, 49], fill=WOOD[2], outline=OUT)   # loft sill
    d.line([51, 47, 76, 47], fill=WOOD[3])
    d.line([51, 50, 76, 50], fill=shade(BARN[0], 0.62))

    # big double door, bottom centre x 48..79
    d.rectangle([46, 62, 81, 95], fill=TRIM, outline=OUT)                    # frame
    d.line([47, 63, 80, 63], fill=(248, 236, 204))
    for x0 in (48, 65):
        d.rectangle([x0, 65, x0 + 14, 95], fill=(122, 74, 42), outline=OUT)
        for xx in range(x0 + 4, x0 + 14, 4):
            d.line([xx, 66, xx, 94], fill=(98, 58, 34))
        for a, b in (((x0 + 1, 68), (x0 + 13, 89)), ((x0 + 13, 68), (x0 + 1, 89))):  # X brace
            d.line([a, b], fill=TRIM)
            d.line([(a[0], a[1] + 1), (b[0], b[1] + 1)], fill=TRIM_D)
        for yy in (66, 89):
            d.rectangle([x0 + 1, yy, x0 + 13, yy + 1], fill=TRIM)
    d.line([63, 65, 63, 95], fill=OUT); d.line([64, 65, 64, 95], fill=OUT)
    for x in (60, 66):
        d.rectangle([x, 78, x + 1, 82], fill=(70, 64, 60), outline=OUT)
    # side windows with warm glow (TownView.WINDOWS puts the night lights here)
    for x in (18, 98):
        window(d, x, 62, 10, 11)
    # stone footing
    stone_base(d, 4, 123, 91, 95, rng)
    d.rectangle([46, 91, 81, 95], fill=DOOR[0], outline=OUT)                  # threshold ramp
    d.line([48, 92, 79, 92], fill=DOOR[3]); d.line([48, 94, 79, 94], fill=DOOR[1])
    save(im, "barn.png")


def workshop():
    rng = random.Random(45)
    W, H = 112, 88
    im, d = new(W, H)
    TIN = [(88, 98, 108), (122, 134, 146), (158, 170, 182), (196, 206, 214)]
    WALL = [(108, 100, 86), (140, 130, 110), (168, 156, 132)]
    # corrugated roof: vertical ribs
    d.polygon([(2, 34), (12, 6), (100, 6), (110, 34)], fill=TIN[1], outline=OUT)
    mask = Image.new("L", (W, H), 0); ImageDraw.Draw(mask).polygon([(3, 33), (13, 7), (99, 7), (109, 33)], fill=255)
    tex, td = new(W, H)
    for x in range(2, 111, 4):
        td.rectangle([x, 6, x + 3, 34], fill=TIN[1])
        td.line([x, 6, x, 34], fill=TIN[3]); td.line([x + 1, 6, x + 1, 34], fill=TIN[2])
        td.line([x + 3, 6, x + 3, 34], fill=TIN[0])
    for y in (13, 24):                                                       # panel overlaps
        td.line([2, y, 110, y], fill=TIN[0]); td.line([2, y + 1, 110, y + 1], fill=TIN[3])
    for _ in range(10):                                                      # rust flecks
        rx, ry = rng.randrange(6, 106), rng.randrange(8, 32)
        td.point([rx, ry], fill=(150, 90, 60)); td.point([rx + 1, ry], fill=(130, 76, 52))
    im.paste(tex, (0, 0), mask)
    d.polygon([(2, 34), (12, 6), (100, 6), (110, 34)], outline=OUT)
    d.rectangle([10, 3, 102, 6], fill=TIN[3], outline=OUT)                   # ridge
    d.line([2, 34, 110, 34], fill=OUT)
    # wall: grey-tan boards
    planks(d, 5, 35, 106, 87, WALL, rng, pw=6)
    d.rectangle([5, 35, 106, 87], outline=OUT)
    d.rectangle([6, 36, 105, 39], fill=shade(WALL[0], 0.75))
    for x in (5, 103):
        d.rectangle([x, 35, x + 3, 87], fill=WOOD[2], outline=OUT)
    # open garage door, bottom centre x 34..77 (centre ~56)
    d.rectangle([32, 48, 79, 87], fill=WOOD[3], outline=OUT)                 # frame
    d.rectangle([34, 50, 77, 87], fill=(34, 26, 24))                         # dark interior
    d.rectangle([34, 50, 77, 56], fill=(52, 42, 38))
    # interior: workbench + tools, tyre
    d.rectangle([40, 70, 62, 74], fill=WOOD[1], outline=OUT); d.rectangle([41, 74, 43, 86], fill=WOOD[0]); d.rectangle([59, 74, 61, 86], fill=WOOD[0])
    d.rectangle([44, 66, 50, 70], fill=(170, 60, 50), outline=OUT)           # toolbox
    d.line([54, 66, 58, 70], fill=TIN[2]); d.line([54, 70, 58, 66], fill=TIN[2])
    d.ellipse([66, 74, 76, 86], fill=(24, 22, 22), outline=(70, 66, 64)); d.ellipse([69, 77, 73, 83], fill=TIN[0])
    d.rectangle([36, 52, 75, 53], fill=GLOW[0])                              # lamp glow on lintel
    # rolled-up door at the top of the opening
    d.rectangle([32, 46, 79, 52], fill=TIN[2], outline=OUT)
    for x in range(33, 79, 3):
        d.line([x, 47, x, 51], fill=TIN[1])
    # windows
    for x in (14, 86):
        window(d, x, 52, 10, 10)
    # chimney (brick) on roof, right
    BR = [(110, 52, 44), (146, 76, 60), (176, 100, 80)]
    d.rectangle([78, 0, 90, 20], fill=BR[1], outline=OUT)
    for y in range(3, 20, 4):
        d.line([79, y, 89, y], fill=BR[0])
    d.line([79, 1, 79, 19], fill=BR[2]); d.line([89, 1, 89, 19], fill=BR[0])
    d.rectangle([77, 0, 91, 2], fill=BR[2], outline=OUT)
    # concrete apron
    d.rectangle([3, 85, 108, 87], fill=STONE[1], outline=OUT); d.line([4, 85, 107, 85], fill=STONE[2])
    save(im, "workshop.png")


def skid():
    im, d = new(12, 12)
    cx = cy = 5.5
    for y in range(12):
        for x in range(12):
            r = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5 / 6.0
            a = max(0.0, 1.0 - r)
            if a > 0:
                im.putpixel((x, y), (20, 16, 14, int(150 * a * a ** 0.5)))
    save(im, "skid.png")


if __name__ == "__main__":
    os.makedirs(SPR, exist_ok=True)
    house(); barn(); workshop(); skid()   # the car is tools/gen_car.py
