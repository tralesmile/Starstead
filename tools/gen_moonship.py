#!/usr/bin/env python3
"""The player's home-built Moon rocket (original, CC0). Deterministic.

Run from repo root:  python3 tools/gen_moonship.py [preview.png]
Writes into assets/sprites/:
  moonship.png        6 frames of 64x160, base bottom centre at (32,158). 0 = empty launch mount, then cumulative
                      1 engine frame + fins, 2 + tanks, 3 + hull and cabin, 4 + nose cone, 5 + engine heart.
  moonship_parts.png  5 frames of 48x48, the crane load for parts 1..5, lifting eye at (24,2).
  moonship_pad.png    224x128 ground decal.
  moonship_crane.png  112x192 farm gantry crane, mast centre x=16, foot y=190, jib underside y=18.
  moonship_flight.png 64x160 the finished rocket off its mount, on landing struts (flight screens and the Moon).
  moonship_crates.png 160x64 delivered materials: 40x32 frames, columns = levels 1..4, row 0 goods, row 1 metal bars.
Light from the top-left, 1px dark outlines. An optional argument saves a 4x preview there.
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw
from gen_vance import img, outline, cyl_shade, shadow, SP, STEEL, OUT

CREAM = [(136, 108, 82), (182, 156, 118), (218, 196, 152), (240, 224, 182), (253, 242, 208)]
TEAL = [(20, 58, 62), (30, 88, 88), (42, 122, 116), (68, 158, 142), (122, 198, 174)]
COPPER = [(92, 46, 30), (138, 72, 40), (184, 102, 54), (218, 138, 74), (248, 188, 118)]
WOOD = [(70, 44, 28), (100, 66, 36), (136, 92, 50), (170, 120, 68), (204, 156, 94)]
IRON = [(40, 40, 48), (62, 62, 72), (88, 90, 100), (120, 124, 134), (160, 164, 172)]
BRASS = [(116, 78, 26), (170, 120, 38), (214, 164, 56), (242, 204, 92), (255, 234, 154)]
GLOW = [(26, 66, 126), (44, 120, 196), (82, 180, 238), (160, 226, 255), (232, 252, 255)]
STONE = [(88, 82, 76), (118, 110, 100), (146, 138, 124), (176, 168, 150)]
ROPE = (214, 180, 120, 255)
ROPE_D = (150, 114, 68, 255)

BX0, BX1 = 19, 44          # rocket body columns (centre line between x=31 and x=32)


def column(d, x0, x1, y0, y1, ramp):
    for x in range(x0, x1 + 1):
        d.line([(x, y0), (x, y1)], fill=cyl_shade(x, x0, x1, ramp))


def band(d, y0, y1, ramp, x0=BX0, x1=BX1):
    column(d, x0, x1, y0, y1, ramp)


def rivets(d, y, x0=BX0 + 2, x1=BX1 - 1, step=4):
    for x in range(x0, x1, step):
        d.point((x, y), fill=COPPER[4] if x < 34 else COPPER[3])
        d.point((x + 1, y + 1), fill=COPPER[0])


def beam(d, a, b, ramp=WOOD, w=3):
    """A thick timber/iron strut with a lit upper-left edge."""
    d.line([a, b], fill=ramp[1], width=w)
    d.line([(a[0] - 1, a[1]), (b[0] - 1, b[1])], fill=ramp[3])


# ---------------------------------------------------------------- launch mount
def scaffold(d):
    """Timber scaffold standing to the right of the rocket (behind the fins)."""
    for x in (51, 58):
        d.rectangle([x, 66, x + 2, 156], fill=WOOD[2])
        d.line([(x, 66), (x, 156)], fill=WOOD[4])
        d.line([(x + 2, 66), (x + 2, 156)], fill=WOOD[1])
    for y in range(72, 134, 20):
        d.line([(54, y + 2), (57, y + 17)], fill=WOOD[1])
        d.line([(57, y + 2), (54, y + 17)], fill=WOOD[2])
    for y in range(76, 136, 6):                       # ladder rungs
        d.line([(54, y), (57, y)], fill=WOOD[3])
    for y in (72, 92, 112):                           # plank landings
        d.rectangle([48, y, 62, y + 2], fill=WOOD[3])
        d.line([(48, y), (62, y)], fill=WOOD[4])
        d.line([(48, y + 2), (62, y + 2)], fill=WOOD[0])
        d.point((52, y + 1), fill=IRON[0]); d.point((59, y + 1), fill=IRON[0])
    d.rectangle([50, 64, 61, 66], fill=WOOD[3])
    d.line([(50, 64), (61, 64)], fill=WOOD[4])


def mount_back(d):
    shadow(d, [1, 149, 63, 159], 80)
    # flame pit between the legs, with rear braces
    d.ellipse([18, 150, 45, 157], fill=(60, 50, 42, 255))
    d.ellipse([22, 151, 41, 156], fill=(40, 34, 32, 255))
    d.line([(12, 144), (24, 152)], fill=IRON[1])
    d.line([(51, 144), (39, 152)], fill=IRON[1])


def mount_front(d):
    # deck: two halves, with a gap in the middle where the nozzle hangs
    for x0, x1 in ((4, 22), (41, 59)):
        d.rectangle([x0, 138, x1, 144], fill=WOOD[2])
        d.rectangle([x0, 138, x1, 139], fill=WOOD[4])
        d.line([(x0, 142), (x1, 142)], fill=WOOD[1])
        d.line([(x0, 144), (x1, 144)], fill=WOOD[0])
        for x in range(x0 + 6, x1, 7):
            d.line([(x, 140), (x, 143)], fill=WOOD[0])
    d.rectangle([22, 138, 41, 140], fill=IRON[2])        # iron cradle ring across the gap
    d.line([(22, 138), (41, 138)], fill=IRON[4])
    for x in (6, 20, 42, 56):
        d.rectangle([x, 140, x + 1, 141], fill=COPPER[3])
    # four legs on stone footings with iron cross braces
    for x in (6, 18, 43, 55):
        d.rectangle([x, 145, x + 3, 154], fill=WOOD[2])
        d.line([(x, 145), (x, 154)], fill=WOOD[4])
        d.line([(x + 3, 145), (x + 3, 154)], fill=WOOD[0])
        d.rectangle([x - 1, 153, x + 4, 157], fill=STONE[2])
        d.line([(x - 1, 153), (x + 4, 153)], fill=STONE[3])
        d.line([(x - 1, 157), (x + 4, 157)], fill=STONE[0])
    for a, b in ((10, 17), (47, 54)):
        d.line([(a, 145), (b, 152)], fill=IRON[3])
        d.line([(a, 152), (b, 145)], fill=IRON[2])


# ---------------------------------------------------------------- rocket stages
def fin_pts(side):
    if side < 0:
        return [(BX0, 106), (13, 116), (8, 128), (8, 141), (13, 141), (BX0, 133)]
    return [(BX1, 106), (50, 116), (55, 128), (55, 141), (50, 141), (BX1, 133)]


def fins_open(d):
    for side in (-1, 1):
        p = fin_pts(side)
        edge = IRON[3] if side < 0 else IRON[2]
        d.line(p + [p[0]], fill=edge, width=2)
        inner = BX0 if side < 0 else BX1
        for a, b in (((inner, 116), p[2]), ((inner, 126), p[1]), ((inner, 126), p[3]), ((inner, 133), p[2])):
            d.line([a, b], fill=WOOD[3] if side < 0 else WOOD[2])
        for q in p[1:5]:
            d.point(q, fill=COPPER[4])


def fins_skin(d):
    for side in (-1, 1):
        p = fin_pts(side)
        d.polygon(p, fill=TEAL[3] if side < 0 else TEAL[1], outline=TEAL[0])
        d.line([p[0], p[1], p[2]], fill=TEAL[4] if side < 0 else TEAL[2])
        inner = BX0 - 1 if side < 0 else BX1 + 1
        for y in (112, 118, 124, 130):
            d.point((inner + side, y), fill=COPPER[4] if side < 0 else COPPER[3])
        for y in (130, 135):
            d.point((p[2][0] - side * 2, y), fill=COPPER[3])


def engine_frame(d):
    # open iron cage: posts, ring formers, diagonal bracing, a copper manifold
    for y in (111, 122, 134):
        d.rectangle([BX0, y, BX1, y + 2], fill=IRON[2])
        d.line([(BX0, y), (BX1, y)], fill=IRON[4])
        d.line([(BX0, y + 2), (BX1, y + 2)], fill=IRON[0])
    for a, b in ((114, 121), (125, 133)):
        d.line([(21, a), (31, b)], fill=IRON[3]); d.line([(31, a), (21, b)], fill=IRON[2])
        d.line([(32, a), (42, b)], fill=IRON[3]); d.line([(42, a), (32, b)], fill=IRON[2])
    for x in (BX0, 31, BX1 - 1):
        d.rectangle([x, 111, x + 1, 137], fill=IRON[3] if x < 40 else IRON[1])
    d.rectangle([25, 125, 38, 131], fill=COPPER[2])
    d.line([(25, 125), (38, 125)], fill=COPPER[4]); d.line([(25, 131), (38, 131)], fill=COPPER[0])
    for x in (27, 35):
        d.rectangle([x, 114, x + 1, 124], fill=COPPER[3])
        d.rectangle([x - 1, 132, x + 2, 137], fill=COPPER[1])
    for x in (21, 31, 41):
        for y in (112, 123, 135):
            d.point((x, y), fill=COPPER[4])


def engine_mouth(d):
    """Plain unfinished throat under the frame until the engine heart goes in."""
    d.polygon([(27, 138), (36, 138), (37, 143), (26, 143)], fill=IRON[1])
    d.line([(27, 139), (26, 143)], fill=IRON[3])


def tanks(d):
    for x0, x1 in ((20, 30), (33, 43)):
        column(d, x0, x1, 82, 108, COPPER)
        d.pieslice([x0, 76, x1, 88], 180, 360, fill=COPPER[3])
        d.line([(x0 + 2, 79), (x0 + 4, 78)], fill=COPPER[4])
        d.pieslice([x0, 103, x1, 111], 0, 180, fill=COPPER[1])
        for y in (85, 95, 105):                              # iron hoops
            column(d, x0, x1, y, y + 1, IRON)
        d.line([(x0 + 3, 87), (x0 + 3, 93)], fill=COPPER[4])
    d.rectangle([31, 82, 32, 111], fill=IRON[1])             # feed pipe
    d.rectangle([30, 99, 33, 101], fill=BRASS[3])
    # outer stringers and the ring former the hull will hang on
    for x in (BX0, BX1):
        d.line([(x, 74), (x, 111)], fill=IRON[4] if x == BX0 else IRON[2])
    d.rectangle([BX0, 74, BX1, 75], fill=IRON[3])
    d.line([(BX0, 74), (BX1, 74)], fill=IRON[4])
    for x in (BX0, 25, 38, BX1):
        d.point((x, 74), fill=COPPER[4])


def porthole(d, cx, cy, r):
    d.ellipse([cx - r, cy - r, cx + r + 1, cy + r + 1], fill=COPPER[2], outline=COPPER[0])
    d.arc([cx - r + 1, cy - r + 1, cx + r, cy + r], 150, 290, fill=COPPER[4])
    k = r - 3
    d.ellipse([cx - k, cy - k, cx + k + 1, cy + k + 1], fill=(48, 86, 112, 255), outline=(30, 44, 62, 255))
    d.line([(cx - k + 2, cy - 1), (cx - 1, cy - k + 2)], fill=(190, 230, 244))
    d.point((cx - k + 2, cy + 1), fill=(150, 204, 228))
    for dx, dy in ((0, -r + 1), (-r + 1, 0), (r, 1), (1, r)):
        d.point((cx + dx, cy + dy), fill=BRASS[4])


def hull(d, finished):
    column(d, BX0, BX1, 46, 136, CREAM)
    for y in (46, 78, 108):                                  # riveted seams
        d.line([(BX0, y + 3), (BX1, y + 3)], fill=CREAM[1])
        rivets(d, y + 1)
    for y in range(86, 106, 5):                              # plank-like panel seam down the side
        d.point((38, y), fill=CREAM[0])
    d.line([(37, 82), (37, 107)], fill=CREAM[1])
    band(d, 73, 77, TEAL)                                    # cabin floor band
    band(d, 132, 136, TEAL)
    porthole(d, 31, 61, 8)
    # little crew hatch with brass handle
    d.rounded_rectangle([24, 88, 34, 106], radius=4, fill=CREAM[2], outline=COPPER[1])
    d.line([(25, 92), (25, 104)], fill=CREAM[4])
    d.rectangle([31, 97, 32, 98], fill=BRASS[1])
    if not finished:
        # bare patches still waiting for paint
        for box in ((20, 113, 28, 121), (37, 87, 43, 93)):
            d.rectangle(box, fill=IRON[3], outline=IRON[1])
            d.point((box[0] + 1, box[1] + 1), fill=COPPER[4]); d.point((box[2] - 1, box[3] - 1), fill=COPPER[3])


def open_top(d):
    """Hatch ring on top of the cabin while the nose is missing."""
    d.ellipse([BX0, 42, BX1, 50], fill=COPPER[2], outline=COPPER[0])
    d.ellipse([BX0 + 3, 43, BX1 - 3, 48], fill=(48, 34, 30, 255))
    d.line([(BX0 + 5, 44), (BX1 - 5, 44)], fill=COPPER[1])
    for x in (23, 31, 40):
        d.line([(x, 40), (x, 43)], fill=IRON[3])


def nose(d):
    top, base = 16, 45
    for y in range(top, base + 1):
        t = (y - top) / (base - top)
        hw = max(3, round(13 * math.sin(t * math.pi / 2) ** 0.85))
        for x in range(32 - hw, 32 + hw):
            d.point((x, y), fill=cyl_shade(x, 32 - hw, 31 + hw, TEAL))
    band(d, 43, 46, COPPER, BX0 - 1, BX1 + 1)
    for x in (21, 26, 31, 36, 41):
        d.point((x, 44), fill=BRASS[4])
    d.line([(27, 29), (24, 37)], fill=TEAL[4])               # gloss
    # brass guidance dome with a glass cap, then the antenna
    d.rectangle([27, 14, 36, 17], fill=BRASS[2])
    d.line([(27, 14), (36, 14)], fill=BRASS[4]); d.line([(27, 17), (36, 17)], fill=BRASS[0])
    d.pieslice([28, 8, 35, 20], 180, 360, fill=(110, 176, 190, 255))
    d.point((30, 10), fill=(230, 252, 255)); d.point((29, 11), fill=(190, 232, 240))
    d.line([(31, 3), (31, 8)], fill=IRON[4])
    d.rectangle([30, 2, 32, 4], fill=COPPER[3])
    d.point((30, 2), fill=COPPER[4])
    d.line([(28, 6), (35, 6)], fill=IRON[3])


def finish_paint(d):
    """Final polish: trim stripes, star badge, gleam."""
    band(d, 49, 50, TEAL)
    band(d, 116, 119, TEAL)
    band(d, 121, 121, COPPER)
    # hand-painted gold star above the hatch
    d.polygon([(29, 79), (30, 82), (33, 82), (31, 84), (32, 87), (29, 85), (26, 87), (27, 84),
               (25, 82), (28, 82)], fill=BRASS[2])
    d.point((29, 81), fill=BRASS[4]); d.point((29, 82), fill=BRASS[4]); d.point((28, 83), fill=BRASS[3])
    d.line([(23, 52), (23, 70)], fill=(255, 252, 232))
    d.line([(23, 90), (23, 112)], fill=(255, 252, 232))


def glow_window(d):
    d.rounded_rectangle([25, 122, 38, 131], radius=3, fill=COPPER[2], outline=COPPER[0])
    d.rectangle([27, 124, 36, 129], fill=GLOW[1])
    d.rectangle([29, 125, 34, 128], fill=GLOW[2])
    d.rectangle([30, 126, 33, 127], fill=GLOW[3])
    d.point((31, 126), fill=GLOW[4])
    d.line([(31, 124), (31, 125)], fill=COPPER[1]); d.line([(32, 128), (32, 129)], fill=COPPER[1])
    d.point((26, 123), fill=BRASS[4])


def nozzle(d):
    for y in range(137, 152):
        hw = 6 + round((y - 137) * 0.4)
        for x in range(32 - hw, 32 + hw):
            d.point((x, y), fill=cyl_shade(x, 32 - hw, 31 + hw, COPPER))
    d.line([(26, 141), (37, 141)], fill=BRASS[2])
    d.line([(23, 150), (40, 150)], fill=BRASS[3]); d.line([(22, 151), (41, 151)], fill=COPPER[0])
    d.line([(28, 152), (35, 152)], fill=GLOW[2])             # faint glow in the throat
    d.line([(30, 153), (33, 153)], fill=GLOW[1] + (170,))


def flag(d):
    d.line([(59, 42), (59, 63)], fill=WOOD[4])
    d.point((59, 41), fill=BRASS[4])
    d.polygon([(58, 43), (52, 44), (48, 43), (48, 51), (52, 52), (58, 51)], fill=(226, 132, 52))
    d.line([(49, 44), (52, 45), (58, 44)], fill=(250, 176, 88))
    d.rectangle([52, 47, 54, 48], fill=CREAM[4])


def ship(stage):
    im, d = img(64, 160)
    mount_back(d)
    scaffold(d)
    outline(im)                                              # scaffold keeps its own edge behind the ship
    r, rd = img(64, 160)
    if stage >= 1:
        if stage >= 3:
            fins_skin(rd)
            hull(rd, stage >= 5)
            if stage == 3:
                open_top(rd)
        else:
            fins_open(rd)
            engine_frame(rd)
            if stage == 2:
                tanks(rd)
        if stage >= 4:
            nose(rd)
        if stage >= 5:
            finish_paint(rd)
            glow_window(rd)
        elif stage < 3:
            engine_mouth(rd)
        outline(r)
    im.alpha_composite(r)
    f, fd = img(64, 160)
    mount_front(fd)
    outline(f)
    im.alpha_composite(f)
    n, nd = img(64, 160)
    if stage >= 5:
        nozzle(nd)
    elif stage >= 3:
        engine_mouth(nd)
    if stage >= 1:
        outline(n)
        im.alpha_composite(n)
    if stage >= 5:
        g, gd = img(64, 160)
        flag(gd)
        outline(g)
        im.alpha_composite(g)
        d = ImageDraw.Draw(im)
        for x, y in ((21, 56), (27, 25), (45, 120)):         # polish sparkles
            d.line([(x - 2, y), (x + 2, y)], fill=(255, 250, 220))
            d.line([(x, y - 2), (x, y + 2)], fill=(255, 250, 220))
            d.point((x, y), fill=(255, 255, 255))
    return im


# ---------------------------------------------------------------- crane loads
def flight_ship():
    """The finished rocket off its launch mount: no deck, no scaffold, a pair of splayed landing struts."""
    im, d = img(64, 160)
    legs, ld = img(64, 160)
    for foot, hip in ((8, 20), (55, 43)):
        ld.line([(hip, 128), (foot, 155)], fill=IRON[2], width=3)
        ld.line([(hip, 128), (foot, 155)], fill=IRON[4])
        ld.rectangle([foot - 4, 154, foot + 4, 157], fill=IRON[3])
        ld.line([(foot - 4, 157), (foot + 4, 157)], fill=IRON[1])
    outline(legs)
    im.alpha_composite(legs)
    r, rd = img(64, 160)
    fins_skin(rd)
    hull(rd, True)
    nose(rd)
    finish_paint(rd)
    glow_window(rd)
    outline(r)
    im.alpha_composite(r)
    n, nd = img(64, 160)
    nozzle(nd)
    outline(n)
    im.alpha_composite(n)
    return im


def sling(im, anchors):
    """Ropes from the lifting eye at (24,2) down to the anchor points, then the iron eye."""
    d = ImageDraw.Draw(im)
    for ax, ay in anchors:
        d.line([(24 + (1 if ax > 24 else -1), 5), (ax + (1 if ax < 24 else -1), ay)], fill=ROPE_D)
        d.line([(24, 5), (ax, ay)], fill=ROPE)
        d.rectangle([ax - 1, ay - 1, ax + 1, ay], fill=IRON[3])
    d.ellipse([21, 0, 27, 6], outline=OUT)
    d.ellipse([22, 1, 26, 5], outline=IRON[4])
    d.point((24, 3), fill=(0, 0, 0, 0))


def crop_from(draw_fns, box):
    """Reuse the full-size rocket drawing for a hanging section."""
    r, rd = img(64, 160)
    for fn in draw_fns:
        fn(rd)
    return r.crop(box)


def part(n):
    im, d = img(48, 48)
    load, ld = img(48, 48)
    if n == 1:     # engine frame
        src = crop_from([engine_frame, engine_mouth], (16, 111, 48, 144))
        load.alpha_composite(src, (8, 13))
        anchors = [(11, 13), (36, 13)]
    elif n == 2:   # tank pair on a strapped cradle
        src = crop_from([tanks], (16, 76, 48, 112))
        load.alpha_composite(src, (8, 11))
        ld = ImageDraw.Draw(load)
        ld.rectangle([9, 43, 38, 46], fill=WOOD[2]); ld.line([(9, 43), (38, 43)], fill=WOOD[4])
        anchors = [(12, 43), (35, 43)]
    elif n == 3:   # hull cabin section
        column(ld, 11, 36, 14, 44, CREAM)
        ld.ellipse([11, 10, 36, 18], fill=COPPER[2], outline=COPPER[0])
        ld.ellipse([15, 12, 32, 16], fill=(48, 34, 30, 255))
        rivets(ld, 19, 13, 36)
        band(ld, 40, 44, TEAL, 11, 36)
        porthole(ld, 23, 29, 8)
        anchors = [(12, 14), (35, 14)]
    elif n == 4:   # nose cone with guidance dome
        src = crop_from([nose], (16, 8, 48, 47))       # the whip antenna is screwed on after the lift
        load.alpha_composite(src, (8, 8))
        anchors = [(15, 38), (32, 38)]
    else:          # the glowing engine heart in a brass cage
        ld.ellipse([11, 15, 36, 40], fill=GLOW[0])
        ld.ellipse([13, 17, 34, 38], fill=GLOW[1])
        ld.ellipse([16, 19, 30, 34], fill=GLOW[2])
        ld.ellipse([18, 21, 27, 30], fill=GLOW[3])
        ld.ellipse([20, 23, 24, 27], fill=GLOW[4])
        ld.arc([14, 15, 33, 40], 0, 360, fill=BRASS[2])
        ld.line([(23, 15), (23, 40)], fill=BRASS[1]); ld.line([(24, 15), (24, 40)], fill=BRASS[3])
        for y0, y1 in ((12, 17), (38, 43)):
            column(ld, 15, 32, y0, y1, COPPER)
            ld.line([(15, y0), (32, y0)], fill=COPPER[4]); ld.line([(15, y1), (32, y1)], fill=COPPER[0])
            for x in (17, 23, 29):
                ld.point((x, y0 + 2), fill=BRASS[4])
        column(ld, 9, 38, 26, 29, BRASS)
        for x in (12, 18, 29, 35):
            ld.point((x, 27), fill=COPPER[0])
        column(ld, 19, 28, 44, 46, IRON)
        anchors = [(16, 12), (31, 12)]
    outline(load)
    if n == 5:     # soft halo behind the heart
        for r, a in ((21, 34), (18, 48), (15, 62)):
            h, hd = img(48, 48)
            hd.ellipse([24 - r, 28 - r, 23 + r, 27 + r], fill=GLOW[2] + (a,))
            im.alpha_composite(h)
    im.alpha_composite(load)
    sling(im, anchors)
    return im


# ---------------------------------------------------------------- pad, crane, crates
def pad():
    W, H = 224, 128
    rnd = random.Random(41)
    im, d = img(W, H)
    # soft ragged gravel skirt
    gravel = [(112, 98, 78), (136, 120, 96), (160, 144, 116), (182, 168, 140)]
    for y in range(H):
        for x in range(W):
            edge = min(x, W - 1 - x, y, H - 1 - y) + rnd.uniform(-2.2, 2.2)
            if edge < 0.5:
                continue
            a = 255 if edge >= 5 else int(60 + edge * 36)
            c = gravel[rnd.choices((0, 1, 2, 3), (2, 10, 6, 1))[0]]
            d.point((x, y), fill=c + (max(0, min(255, a)),))
    for _ in range(150):                                     # larger pebbles, lit top-left
        x, y = rnd.randrange(5, W - 8), rnd.randrange(5, H - 8)
        d.rectangle([x, y, x + 2, y + 1], fill=gravel[2])
        d.point((x, y), fill=gravel[3]); d.line([(x + 1, y + 2), (x + 3, y + 2)], fill=gravel[0])
    # packed concrete bed
    x0, y0, x1, y1 = 14, 13, W - 15, H - 14
    conc = [(138, 128, 110), (154, 144, 124), (166, 156, 136), (180, 170, 150)]
    d.rectangle([x0, y0, x1, y1], fill=conc[2])
    for _ in range(1500):
        x, y = rnd.randrange(x0, x1), rnd.randrange(y0, y1)
        d.point((x, y), fill=conc[rnd.choices((0, 1, 3), (1, 4, 3))[0]])
    for x in (x0 + 65, x0 + 130):                            # slab joints
        d.line([(x, y0), (x, y1)], fill=conc[0]); d.line([(x + 1, y0), (x + 1, y1)], fill=conc[3])
    d.line([(x0, 64), (x1, 64)], fill=conc[0]); d.line([(x0, 65), (x1, 65)], fill=conc[3])
    # hand-painted teal and cream landing ring in the middle
    d.ellipse([74, 38, 149, 89], outline=TEAL[3], width=3)
    d.ellipse([80, 42, 143, 85], outline=CREAM[2], width=1)
    for _ in range(90):                                      # worn paint
        a = rnd.uniform(0, math.tau)
        x, y = int(111.5 + 36.5 * math.cos(a)), int(63.5 + 24.5 * math.sin(a))
        d.point((x, y), fill=conc[2])
    # a short crack and moss in the joints
    d.line([(40, 30), (47, 34), (49, 40), (56, 43)], fill=conc[0])
    for mx, my in ((79, 16), (80, 108), (144, 63), (18, 66), (200, 20), (198, 104)):
        for _ in range(14):
            d.point((mx + rnd.randrange(-4, 5), my + rnd.randrange(-2, 3)),
                    fill=rnd.choice(((92, 120, 56), (116, 146, 66))))
    # timber edging sleepers with iron straps and corner posts
    def sleeper(bx0, by0, bx1, by1, horiz):
        d.rectangle([bx0, by0, bx1, by1], fill=WOOD[2], outline=WOOD[0])
        if horiz:
            d.line([(bx0 + 1, by0 + 1), (bx1 - 1, by0 + 1)], fill=WOOD[4])
            d.line([(bx0 + 4, by0 + 3), (bx1 - 5, by0 + 3)], fill=WOOD[1])
        else:
            d.line([(bx0 + 1, by0 + 1), (bx0 + 1, by1 - 1)], fill=WOOD[4])
            d.line([(bx0 + 3, by0 + 4), (bx0 + 3, by1 - 5)], fill=WOOD[1])
    for k in range(6):
        a = x0 - 4 + k * 33
        b = min(a + 32, x1 + 4)
        sleeper(a, y0 - 5, b, y0, True)
        sleeper(a, y1, b, y1 + 5, True)
        d.line([(a, y1 + 6), (b, y1 + 6)], fill=(60, 44, 30, 130))
    for k in range(3):
        a = y0 + 1 + k * 34
        b = min(a + 33, y1 - 1)
        sleeper(x0 - 5, a, x0, b, False)
        sleeper(x1, a, x1 + 5, b, False)
    for cx in (x0 - 3, x1 + 3):
        for cy in (y0 - 3, y1 + 2):
            d.rectangle([cx - 4, cy - 4, cx + 4, cy + 4], fill=WOOD[3], outline=WOOD[0])
            d.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], outline=WOOD[1])
            d.line([(cx - 3, cy - 3), (cx + 2, cy - 3)], fill=WOOD[4])
    for k in range(1, 6):
        for y in (y0 - 3, y1 + 2):
            x = x0 - 4 + k * 33
            d.rectangle([x - 2, y - 1, x + 1, y + 1], fill=IRON[2])
            d.point((x - 2, y - 1), fill=IRON[4])
    return im


JIB_TOP, JIB_BOT = 11, 17      # painted rows of the jib; the outline adds row 18


def crane():
    im, d = img(112, 192)
    shadow(d, [1, 180, 36, 191], 80)
    d.rectangle([15, 1, 17, JIB_TOP], fill=WOOD[2]); d.line([(15, 1), (15, JIB_TOP)], fill=WOOD[4])
    d.rectangle([14, 1, 18, 2], fill=COPPER[3])
    # mast: two timber posts with iron cross bracing
    for x in (10, 20):
        d.rectangle([x, JIB_TOP, x + 2, 184], fill=WOOD[2])
        d.line([(x, JIB_TOP), (x, 184)], fill=WOOD[4])
        d.line([(x + 2, JIB_TOP), (x + 2, 184)], fill=WOOD[1])
    for y in range(24, 168, 24):
        d.rectangle([10, y, 22, y + 2], fill=WOOD[3])
        d.line([(10, y + 2), (22, y + 2)], fill=WOOD[0])
        d.point((11, y + 1), fill=COPPER[4]); d.point((21, y + 1), fill=COPPER[3])
    # knee brace under the jib
    beam(d, (23, 48), (52, JIB_BOT + 1))
    # jib: timber beam, x 3..108
    d.rectangle([3, JIB_TOP, 108, JIB_BOT], fill=WOOD[2])
    d.line([(3, JIB_TOP), (108, JIB_TOP)], fill=WOOD[4])
    d.line([(3, JIB_TOP + 1), (108, JIB_TOP + 1)], fill=WOOD[3])
    d.line([(3, JIB_BOT - 1), (108, JIB_BOT - 1)], fill=WOOD[1])
    d.line([(3, JIB_BOT), (108, JIB_BOT)], fill=WOOD[0])
    for x in (9, 22, 40, 62, 82, 100):                       # iron straps
        d.rectangle([x, JIB_TOP, x + 2, JIB_BOT], fill=IRON[2])
        d.line([(x, JIB_TOP), (x, JIB_BOT)], fill=IRON[4])
        d.point((x + 1, JIB_TOP + 3), fill=COPPER[4])
    d.rectangle([103, JIB_TOP - 1, 108, JIB_BOT], fill=TEAL[2])   # tip cap with sheave
    d.ellipse([103, JIB_TOP, 108, JIB_TOP + 5], fill=COPPER[3], outline=COPPER[0])
    d.point((105, JIB_TOP + 2), fill=BRASS[4])
    # counterweight: a crate of fieldstones hanging at the back
    d.line([(4, JIB_BOT), (4, 22)], fill=IRON[3]); d.line([(8, JIB_BOT), (8, 22)], fill=IRON[2])
    d.rectangle([2, 22, 9, 34], fill=WOOD[2])
    for x, y, c in ((3, 23, 3), (6, 24, 2), (4, 28, 2), (7, 29, 1), (3, 31, 1)):
        d.rectangle([x, y, x + 2, y + 2], fill=STONE[c])
    d.line([(2, 27), (9, 27)], fill=WOOD[4]); d.line([(2, 34), (9, 34)], fill=WOOD[0])
    # hand winch on the mast
    d.ellipse([19, 151, 31, 163], fill=COPPER[2], outline=COPPER[0])
    d.arc([20, 152, 30, 162], 150, 290, fill=COPPER[4])
    for a, b in (((25, 152), (25, 162)), ((20, 157), (30, 157))):
        d.line([a, b], fill=IRON[1])
    d.rectangle([24, 156, 26, 158], fill=BRASS[3])
    d.line([(27, 157), (31, 164)], fill=IRON[3]); d.rectangle([30, 163, 33, 165], fill=WOOD[4])
    # foot: angled struts, sleeper cross base and stones
    beam(d, (4, 183), (11, 162))
    beam(d, (29, 183), (22, 170))
    d.rectangle([2, 182, 31, 187], fill=WOOD[2])
    d.line([(2, 182), (31, 182)], fill=WOOD[4]); d.line([(2, 187), (31, 187)], fill=WOOD[0])
    for x in (4, 15, 28):
        d.rectangle([x, 184, x + 1, 185], fill=IRON[4])
    for x in (2, 25):
        d.rectangle([x, 187, x + 6, 190], fill=STONE[2])
        d.line([(x, 187), (x + 6, 187)], fill=STONE[3]); d.line([(x, 190), (x + 6, 190)], fill=STONE[0])
    outline(im)
    d = ImageDraw.Draw(im)
    for y in range(24, 168, 24):                             # thin cross braces: the lattice stays see-through
        d.line([(14, y + 4), (18, y + 21)], fill=IRON[3])
        d.line([(18, y + 4), (14, y + 21)], fill=IRON[1])
    # tie rods from the king post to the jib and the counter-jib
    for end in ((102, JIB_TOP - 2), (62, JIB_TOP - 2), (4, JIB_TOP - 2)):
        d.line([(14 if end[0] < 16 else 19, 3), end], fill=OUT)
    return im


def crate(d, x0, y0, x1, y1):
    d.rectangle([x0, y0, x1, y1], fill=WOOD[3])
    d.rectangle([x0, y0, x1, y0 + 2], fill=WOOD[4])
    d.line([(x0 + 2, y0 + 4), (x1 - 2, y1 - 2)], fill=WOOD[1], width=2)
    d.rectangle([x0, y0 + 3, x0 + 1, y1], fill=WOOD[2])
    d.rectangle([x1 - 1, y0 + 3, x1, y1], fill=WOOD[1])
    d.line([(x0, y1), (x1, y1)], fill=WOOD[0])
    d.line([(x0, y0 + 3), (x1, y0 + 3)], fill=WOOD[1])
    for px, py in ((x0 + 1, y0 + 1), (x1 - 1, y0 + 1), (x0 + 1, y1 - 2), (x1 - 1, y1 - 2)):
        d.point((px, py), fill=IRON[0])


def ingot(d, x, y, ramp):
    d.polygon([(x + 2, y), (x + 9, y), (x + 11, y + 4), (x, y + 4)], fill=ramp[2])
    d.line([(x + 2, y), (x + 9, y)], fill=ramp[4]); d.line([(x + 2, y + 1), (x + 8, y + 1)], fill=ramp[3])
    d.line([(x, y + 4), (x + 11, y + 4)], fill=ramp[0])


def layered(im, draws):
    """Each piece gets its own 1px outline, painted back to front."""
    for fn in draws:
        layer, d = img(40, 32)
        fn(d)
        outline(layer)
        im.alpha_composite(layer)


def goods(level):
    """Crates and sundries (everything that is not a metal bar), level 1..4."""
    im, d = img(40, 32)
    shadow(d, [1, 24, [22, 38, 38, 39][level - 1], 31], 75)

    def front(d):
        crate(d, 2, 15, 18, 28)
        d.rectangle([7, 21, 13, 25], fill=TEAL[2]); d.line([(7, 21), (13, 21)], fill=TEAL[4])

    def side(d):
        crate(d, 21, 17, 35, 28)

    def top(d):
        crate(d, 9, 3, 24, 15)

    def coil(d):                                             # copper pipe leaning on the pile
        d.ellipse([26, 7, 37, 19], outline=COPPER[2], width=3)
        d.arc([27, 8, 36, 18], 150, 290, fill=COPPER[4])

    def timber(d):                                           # a few sawn lengths laid across the front
        for x0, y in ((17, 26), (20, 23)):
            d.rectangle([x0, y, x0 + 18, y + 2], fill=WOOD[2])
            d.line([(x0, y), (x0 + 18, y)], fill=WOOD[4])
            d.rectangle([x0 + 17, y, x0 + 18, y + 2], fill=CREAM[2])
        d.line([(25, 22), (25, 29)], fill=ROPE_D); d.line([(26, 22), (26, 29)], fill=ROPE)

    layered(im, [[front], [front, side], [top, front, side], [top, coil, front, side, timber]][level - 1])
    return im


def bars(level):
    """Metal bars stacked on a pallet, level 1..4."""
    im, d = img(40, 32)
    shadow(d, [1, 24, 39, 31], 75)

    def pallet(d):
        d.rectangle([2, 27, 37, 29], fill=WOOD[2]); d.line([(2, 27), (37, 27)], fill=WOOD[4])
        for x in (4, 19, 33):
            d.rectangle([x, 29, x + 2, 30], fill=WOOD[1])

    # bottom row first, so each higher bar sits on top
    if level < 3:
        spots = [(3, 22, IRON), (15, 22, COPPER), (27, 22, IRON), (9, 17, COPPER)]
        if level == 1:
            spots = [(8, 22, IRON), (21, 22, COPPER)]
    else:
        spots = [(3, 22, IRON), (15, 22, COPPER), (27, 22, IRON), (3, 17, COPPER), (15, 17, IRON), (27, 17, COPPER),
                 (9, 12, IRON), (21, 12, BRASS), (15, 7, COPPER)]
        spots = spots[:7 if level == 3 else 9]
    layered(im, [pallet] + [lambda d, b=b: ingot(d, *b) for b in spots])
    return im


def crates():
    """4x2 sheet of 40x32: columns are levels 1..4, row 0 goods, row 1 metal bars."""
    out = Image.new("RGBA", (160, 64), (0, 0, 0, 0))
    for i in range(4):
        out.paste(goods(i + 1), (40 * i, 0))
        out.paste(bars(i + 1), (40 * i, 32))
    return out


def strip(frames):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.paste(f, (i * w, 0))
    return out


def preview(items, path):
    """4x preview on grass: the stages, the loads, the props, and the ship assembled on its pad with the crane."""
    pv = Image.new("RGBA", (500, 520), (110, 150, 80, 255))
    pv.alpha_composite(items["moonship"], (8, 4))
    pv.alpha_composite(items["moonship_parts"], (8, 172))
    pv.alpha_composite(items["moonship_crates"], (270, 180))
    pv.alpha_composite(items["moonship_pad"], (8, 372))
    pv.alpha_composite(items["moonship_crane"], (36, 262))
    pv.alpha_composite(items["moonship"].crop((320, 0, 384, 160)), (104, 288))
    pv.alpha_composite(items["moonship_parts"].crop((96, 0, 144, 48)), (246, 232))
    pv.alpha_composite(items["moonship_crane"], (340, 230))
    pv.alpha_composite(items["moonship_parts"].crop((192, 0, 240, 48)), (340 + 80, 230 + 18))
    pv.resize((pv.width * 4, pv.height * 4), Image.NEAREST).save(path)


def main():
    items = {
        "moonship": strip([ship(s) for s in range(6)]),
        "moonship_parts": strip([part(n) for n in range(1, 6)]),
        "moonship_pad": pad(),
        "moonship_crane": crane(),
        "moonship_crates": crates(),
        "moonship_flight": flight_ship(),
    }
    for k, im in items.items():
        im.save(os.path.join(SP, k + ".png"))
        print("wrote", k, im.size)
    if len(sys.argv) > 1:
        preview(items, sys.argv[1])


if __name__ == "__main__":
    main()
