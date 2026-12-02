#!/usr/bin/env python3
"""Rover cargo rack overlay + repair bay prop (original, CC0). Deterministic.

Run from repo root:  python3 tools/gen_rover_bay.py
Writes into assets/sprites/:
  moon_buggy_rack.png  448x88 overlay for moon_buggy.png: 8 columns of 56x44 (same frame order: 0 down, 1 left,
                       2 right, 3 up, 4..7 alternate-tread copies, identical here), row 0 = empty cargo rack on
                       the rear deck, row 1 (y=44) = loaded (regolith lumps, ice chunk, ilmenite chunk).
                       Draw it at the same offset as the buggy, above it.
  moon_bay.png         32x48 repair bay: workbench, spare wheel, wrench, amber lamp. Base about y=44.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw
from gen_vance import img, outline, SP
from gen_moon import METAL, WARM, ROCK, ICE, ILM, CRUST, HULL
from gen_buggy import wheel_s, C

W, H = 56, 44
DARK = (26, 26, 32, 255)


def lump(d, cx, cy, rx, ry, ramp):
    """Rounded lump: dark rim, top-left light, shaded lower right."""
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=C(ramp[2]), outline=C(ramp[0]))
    d.arc([cx - rx + 1, cy - ry + 1, cx + rx - 1, cy + ry - 1], 20, 150, fill=C(ramp[1]))
    d.arc([cx - rx + 1, cy - ry + 1, cx + rx - 1, cy + ry - 1], 180, 290, fill=C(ramp[3]))
    d.point((cx - rx // 2, cy - ry // 2), fill=C(ramp[4]))


def chunk(d, pts, ramp, glint):
    d.polygon(pts, fill=C(ramp[2]), outline=C(ramp[0]))
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
    d.line([(min(xs) + 1, min(ys) + 2), (min(xs) + 2, min(ys) + 1)], fill=C(ramp[3]))
    d.point((min(xs) + 2, min(ys) + 2), fill=C(ramp[4]))
    d.line([(max(xs) - 1, max(ys) - 2), (max(xs) - 2, max(ys) - 1)], fill=C(ramp[1]))
    for g in glint:
        d.point(g, fill=C(ramp[5] if len(ramp) > 5 else ramp[4]))


def load_fb(d, x0, x1, ytop):
    """Heap seen from front/back, resting on a platform whose top is at ytop+6."""
    cx = (x0 + x1) // 2
    b = ytop + 6
    lump(d, cx - 8, b - 1, 5, 3, ROCK); lump(d, cx + 6, b - 1, 6, 3, ROCK)
    lump(d, cx - 2, b - 4, 6, 3, ROCK); lump(d, cx + 9, b - 5, 3, 2, ROCK)
    chunk(d, [(cx - 10, b - 4), (cx - 7, b - 9), (cx - 3, b - 8), (cx - 3, b - 4)], ICE, [(cx - 6, b - 8)])
    chunk(d, [(cx + 2, b - 5), (cx + 4, b - 9), (cx + 8, b - 8), (cx + 9, b - 4)], ILM, [(cx + 5, b - 8)])
    lump(d, cx - 4, b + 1, 4, 2, ROCK)


def rack_fb(loaded, y0):
    """Rack seen from the front or back: flatbed slab, corner posts, a rail along the near edge."""
    im, d = img(W, H)
    x0, x1 = 14, 41
    y1 = y0 + 10
    # far rail
    d.rectangle([x0, y0, x1, y0 + 1], fill=C(CRUST[1])); d.line([(x0, y0), (x1, y0)], fill=C(CRUST[3]))
    # flatbed
    d.rectangle([x0 + 1, y0 + 2, x1 - 1, y1 - 3], fill=C(METAL[1]))
    for x in range(x0 + 3, x1 - 1, 4):
        d.line([(x, y0 + 2), (x, y1 - 3)], fill=C(METAL[0]))
    d.line([(x0 + 1, y0 + 2), (x1 - 1, y0 + 2)], fill=C(METAL[2]))
    # near rail + corner posts
    d.rectangle([x0, y1 - 3, x1, y1 - 1], fill=C(CRUST[2]))
    d.line([(x0, y1 - 3), (x1, y1 - 3)], fill=C(CRUST[4]))
    d.line([(x0 + 1, y1 - 1), (x1 - 1, y1 - 1)], fill=C(CRUST[0]))
    for x in (x0, x1 - 2):
        d.rectangle([x, y0 - 2, x + 2, y1 - 1], fill=C(CRUST[2]))
        d.line([(x, y0 - 2), (x, y1 - 1)], fill=C(CRUST[4]))
        d.line([(x + 2, y0 - 1), (x + 2, y1 - 1)], fill=C(CRUST[0]))
    if loaded:
        load_fb(d, x0, x1, y0 + 3)
    outline(im)
    return im


def rack_side():
    """Rack on the rear pod, side-on facing left (rear = right). Mirrored for facing right."""
    im, d = img(W, H)
    x0, x1, yb = 37, 53, 20          # slab top yb, resting on the rear pod
    d.rectangle([x0, yb, x1, yb + 2], fill=C(CRUST[2]))
    d.line([(x0, yb), (x1, yb)], fill=C(CRUST[4]))
    d.line([(x0, yb + 2), (x1, yb + 2)], fill=C(CRUST[0]))
    for x in (x0, x1 - 1):            # end posts
        d.rectangle([x, yb - 5, x + 1, yb + 2], fill=C(CRUST[2]))
        d.line([(x, yb - 5), (x, yb + 2)], fill=C(CRUST[4]))
    d.line([(x0, yb - 5), (x1, yb - 5)], fill=C(CRUST[3]))
    d.line([(x0, yb - 3), (x1, yb - 3)], fill=C(CRUST[1]))
    outline(im)
    return im


def load_side():
    im, d = img(W, H)
    b = 19
    lump(d, 41, b - 1, 4, 3, ROCK); lump(d, 50, b - 1, 3, 3, ROCK); lump(d, 45, b - 3, 4, 3, ROCK)
    chunk(d, [(39, b - 4), (41, b - 9), (45, b - 9), (45, b - 4)], ICE, [(42, b - 8)])
    chunk(d, [(46, b - 5), (48, b - 9), (51, b - 8), (52, b - 4)], ILM, [(49, b - 8)])
    return im


def side_frame(loaded, left):
    im = rack_side()
    if loaded:
        ld = load_side()
        im.alpha_composite(ld)
        outline(im)
    return im if left else im.transpose(Image.FLIP_LEFT_RIGHT)


def rack_sheet():
    sheet = Image.new("RGBA", (W * 8, H * 2), (0, 0, 0, 0))
    for row, loaded in enumerate((False, True)):
        frames = [rack_fb(loaded, 6), side_frame(loaded, True), side_frame(loaded, False), rack_fb(loaded, 29)]
        for i in range(8):
            sheet.alpha_composite(frames[i % 4], (i * W, row * H))
    return sheet


# ---------------------------------------------------------------- repair bay
def bay():
    out, d = img(32, 48)
    d.ellipse([0, 39, 31, 47], fill=(18, 16, 30, 85))
    b, d = img(32, 48)
    # pegboard back panel with hung tools
    d.rectangle([6, 8, 29, 24], fill=C(METAL[1]))
    d.line([(6, 8), (29, 8)], fill=C(METAL[3])); d.line([(6, 8), (6, 24)], fill=C(METAL[2]))
    d.line([(29, 9), (29, 24)], fill=C(METAL[0]))
    for y in (11, 15, 19, 23):
        for x in range(9, 29, 4):
            d.point((x, y), fill=C(METAL[0]))
    d.line([(11, 12), (11, 20)], fill=C(HULL[3])); d.rectangle([10, 11, 12, 12], fill=C(HULL[2]))   # hung spanner
    d.rectangle([17, 11, 19, 18], fill=C(METAL[0])); d.rectangle([17, 11, 19, 12], fill=C(WARM[2]))  # screwdriver
    # legs and lower shelf
    for x in (4, 27):
        d.rectangle([x, 29, x + 1, 43], fill=C(METAL[2])); d.line([(x, 29), (x, 43)], fill=C(METAL[3]))
    d.rectangle([4, 38, 28, 39], fill=C(METAL[1])); d.line([(4, 38), (28, 38)], fill=C(METAL[2]))
    d.rectangle([22, 33, 28, 37], fill=C(WARM[0])); d.line([(22, 33), (28, 33)], fill=C(WARM[2]))      # parts crate
    d.line([(24, 35), (26, 35)], fill=C(WARM[1]))
    # bench top slab: lit top, front face, dark underside
    d.rectangle([1, 25, 30, 28], fill=C(CRUST[2]))
    d.line([(1, 25), (30, 25)], fill=C(CRUST[4])); d.line([(1, 26), (30, 26)], fill=C(CRUST[3]))
    d.rectangle([1, 28, 30, 30], fill=C(CRUST[1])); d.line([(2, 30), (30, 30)], fill=C(CRUST[0]))
    # amber lamp on the bench (right) with a bent arm
    d.line([(26, 24), (26, 19)], fill=C(METAL[3])); d.line([(26, 19), (23, 17)], fill=C(METAL[3]))
    # wrench lying on the bench top (dark steel so it reads against the tan slab)
    d.line([(7, 26), (15, 26)], fill=C(METAL[2])); d.line([(7, 27), (15, 27)], fill=C(METAL[0]))
    d.rectangle([5, 25, 7, 28], fill=C(METAL[2]), outline=C(METAL[0])); d.point((6, 26), fill=C(CRUST[2]))
    d.rectangle([15, 25, 17, 28], fill=C(METAL[2]), outline=C(METAL[0])); d.point((16, 26), fill=C(CRUST[2]))
    outline(b)
    out.alpha_composite(b)
    # spare wheel leaning on the bench front (left)
    w, wd = img(32, 48)
    wheel_s(wd, 10, 37, 7, 0)
    outline(w)
    out.alpha_composite(w)
    # lamp head + glow
    g = Image.new("RGBA", (32, 48), (0, 0, 0, 0)); gd = ImageDraw.Draw(g)
    for r, a in ((7, 30), (5, 60)):
        gd.ellipse([22 - r, 19 - r, 22 + r, 19 + r], fill=(252, 188, 70, a))
    out.alpha_composite(g)
    od = ImageDraw.Draw(out)
    od.rectangle([20, 16, 24, 19], fill=C(WARM[2]), outline=C(WARM[0]))
    od.rectangle([21, 17, 23, 18], fill=C(WARM[3])); od.point((21, 17), fill=C(WARM[4]))
    return out


def main():
    r = rack_sheet(); r.save(os.path.join(SP, "moon_buggy_rack.png")); print("wrote moon_buggy_rack", r.size)
    b = bay(); b.save(os.path.join(SP, "moon_bay.png")); print("wrote moon_bay", b.size)
    if len(sys.argv) > 1:   # preview: rack over buggy + bay, 4x
        bug = Image.open(os.path.join(SP, "moon_buggy.png")).convert("RGBA")
        pv = Image.new("RGBA", (W * 4, H * 2 + 48), (118, 117, 123, 255))
        for row in range(2):
            for i in range(4):
                pv.alpha_composite(bug.crop((i * W, 0, i * W + W, H)), (i * W, row * H))
                pv.alpha_composite(r.crop((i * W, row * H, i * W + W, row * H + H)), (i * W, row * H))
        pv.alpha_composite(b, (0, H * 2))
        pv.resize((pv.width * 4, pv.height * 4), Image.NEAREST).save(sys.argv[1])


if __name__ == "__main__":
    main()
