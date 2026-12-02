#!/usr/bin/env python3
"""Moon buggy and trial gate sprites (original, CC0). Deterministic.

Run from repo root:  python3 tools/gen_buggy.py [contact_sheet.png]
Writes into assets/sprites/:
  moon_buggy.png  8 frames of 56x44 in one row, base (ground contact) bottom centre about y=40.
                  0 down (facing camera), 1 left, 2 right, 3 up, 4..7 the same headings with the wheels in the
                  alternate tread position (wheel-turn frame). The rider is NOT drawn: the open seat tub sits
                  at the centre (down/up: about x 19..36, y 14..27; left/right: about x 22..36, y 12..24).
  moon_gate.png   2 frames of 32x48 trial gate posts, base bottom centre about y=44: 0 amber posts with lit
                  beacon lamps, 1 green posts lit (passed). No banner; the span is drawn in code.
Light from the top-left, 1px dark outlines, white/orange body like the rest of the moon props.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw
from gen_vance import img, outline, SP
from gen_moon import HULL, METAL, ORANGE, WARM, GOLD, CREAM, strip

W, H = 56, 44
TIRE = [(18, 18, 24), (34, 34, 42), (52, 52, 62), (76, 76, 88)]
SEAT = [(30, 26, 40), (46, 40, 60), (66, 58, 84)]
C = lambda c: tuple(c) + (255,)


def shade_shadow(w=W, h=H):
    im, d = img(w, h)
    d.ellipse([3, 31, 52, 43], fill=(18, 16, 30, 90))
    return im


def wheel_v(d, x0, y0, w, h, phase):
    """Tyre seen from the front/back: tall rounded block, horizontal tread bars."""
    d.rounded_rectangle([x0, y0, x0 + w - 1, y0 + h - 1], radius=3, fill=C(TIRE[1]))
    d.rectangle([x0 + w - 3, y0 + 2, x0 + w - 2, y0 + h - 3], fill=C(TIRE[0]))      # shaded right side
    d.line([(x0 + 1, y0 + 2), (x0 + 1, y0 + h - 3)], fill=C(TIRE[3]))              # lit left side
    d.line([(x0 + 2, y0), (x0 + w - 4, y0)], fill=C(TIRE[3]))                      # lit top
    for y in range(y0 + 2 + phase * 2, y0 + h - 2, 4):                             # tread bars
        d.line([(x0 + 2, y), (x0 + w - 3, y)], fill=C(TIRE[0]))
        d.line([(x0 + 2, y + 1), (x0 + w - 4, y + 1)], fill=C(TIRE[2]))


def wheel_s(d, cx, cy, r, phase, far=False):
    """Tyre seen from the side: round, hub with lug bolts that rotate with phase."""
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=C(TIRE[0] if far else TIRE[1]))
    if far:
        d.arc([cx - r, cy - r, cx + r, cy + r], 180, 270, fill=C(TIRE[2]))
        return
    d.arc([cx - r, cy - r, cx + r, cy + r], 160, 280, fill=C(TIRE[3]))
    for k in range(8):                                                             # tread blocks round the rim
        a = (k + phase * 0.5) * math.pi / 4
        x, y = cx + math.cos(a) * (r - 0.5), cy + math.sin(a) * (r - 0.5)
        d.point((int(round(x)), int(round(y))), fill=C(TIRE[0]))
    hr = r - 4
    d.ellipse([cx - hr, cy - hr, cx + hr, cy + hr], fill=C(HULL[2]), outline=C(METAL[1]))
    d.arc([cx - hr, cy - hr, cx + hr, cy + hr], 150, 280, fill=C(HULL[5]))
    for k in range(3):
        a = (k * 2 + phase) * math.pi / 3
        d.point((int(round(cx + math.cos(a) * 1.4)), int(round(cy + math.sin(a) * 1.4))), fill=C(METAL[0]))
    d.point((cx, cy), fill=C(METAL[0]))


def panel(d, box, ramp_main=ORANGE, hi=True):
    x0, y0, x1, y1 = box
    d.rounded_rectangle(box, radius=3, fill=C(ramp_main[2]))
    d.line([(x0 + 2, y1), (x1 - 2, y1)], fill=C(ramp_main[1]))
    d.line([(x1, y0 + 2), (x1, y1 - 2)], fill=C(ramp_main[1]))
    if hi:
        d.line([(x0 + 2, y0), (x1 - 3, y0)], fill=C(ramp_main[3]))
        d.line([(x0, y0 + 2), (x0, y1 - 3)], fill=C(ramp_main[3]))


def seat_tub(d, box):
    """Open driver's tub: dark sunken floor with a seat pad, left for the player sprite to cover."""
    x0, y0, x1, y1 = box
    d.rounded_rectangle(box, radius=3, fill=C(SEAT[0]))
    d.line([(x0 + 1, y0 + 1), (x1 - 2, y0 + 1)], fill=C(SEAT[1]))
    d.rectangle([x0 + 3, y1 - 6, x1 - 3, y1 - 2], fill=C(SEAT[1]))
    d.line([(x0 + 3, y1 - 6), (x1 - 3, y1 - 6)], fill=C(SEAT[2]))


def tube(d, pts, w=1):
    d.line(pts, fill=C(METAL[3]), width=w)


def lamp(d, x, y, c=WARM):
    d.rectangle([x, y, x + 2, y + 1], fill=C(c[3]))
    d.point((x, y), fill=C(c[4]))


def front_back(back, phase):
    """Facing the camera (down) or away from it (up)."""
    out = shade_shadow()
    b, d = img(W, H)
    wx = (3, 44)
    rear_y, front_y = (8, 30)
    if back:
        rear_y, front_y = (24, 4)
        front_y = 4
    # axles
    for y in (rear_y + 3, front_y + 3):
        d.rectangle([10, y + 2, 45, y + 5], fill=C(METAL[1]))
    # far (upper) wheels first so the body overlaps them
    ys = sorted((rear_y, front_y))
    for wy in ys:
        for x in wx:
            wheel_v(d, x, wy, 9, 12, phase)
        if wy == ys[0]:
            # body drawn between the two wheel rows
            pass
    # body tub (white side pods) and nose
    if not back:
        panel(d, (11, 12, 44, 34), HULL, True)                 # chassis
        seat_tub(d, (18, 13, 37, 27))
        # roll bar over the seat
        tube(d, [(16, 13), (16, 6), (39, 6), (39, 13)], 2)
        d.line([(17, 6), (38, 6)], fill=C(METAL[4]))
        # hood and bumper at the front (bottom)
        panel(d, (13, 27, 42, 38), ORANGE, True)
        d.rectangle([20, 29, 35, 31], fill=C(HULL[3])); d.line([(20, 29), (35, 29)], fill=C(HULL[5]))
        lamp(d, 15, 33); lamp(d, 38, 33)
        d.rectangle([22, 35, 33, 37], fill=C(METAL[2])); d.line([(22, 35), (33, 35)], fill=C(METAL[4]))
        d.rectangle([10, 22, 12, 30], fill=C(HULL[3])); d.rectangle([43, 22, 45, 30], fill=C(HULL[1]))
    else:
        panel(d, (11, 14, 44, 33), HULL, True)
        panel(d, (13, 5, 42, 16), ORANGE, True)                # nose (top)
        d.rectangle([20, 7, 35, 9], fill=C(HULL[3])); d.line([(20, 7), (35, 7)], fill=C(HULL[5]))
        d.rectangle([22, 12, 33, 14], fill=C(METAL[2]))
        seat_tub(d, (18, 16, 37, 30))
        tube(d, [(16, 31), (16, 36), (39, 36), (39, 31)], 2)
        d.line([(17, 36), (38, 36)], fill=C(METAL[4]))
        lamp(d, 15, 9, ((120, 30, 28),) * 5); lamp(d, 38, 9, ((120, 30, 28),) * 5)
        d.rectangle([22, 32, 33, 34], fill=C(ORANGE[1]))        # engine cover
        d.rectangle([10, 22, 12, 30], fill=C(HULL[3])); d.rectangle([43, 22, 45, 30], fill=C(HULL[1]))
    outline(b)
    out.alpha_composite(b)
    return out


def side(left, phase):
    """Side-on buggy (left = facing left, right = facing right). Drawn facing left then mirrored."""
    out = shade_shadow()
    b, d = img(W, H)
    # far-side wheels peek above the body
    wheel_s(d, 14, 29, 6, phase, far=True); wheel_s(d, 44, 29, 6, phase, far=True)
    # far roll-bar leg and seat tub (open), behind the near body
    seat_tub(d, (23, 15, 38, 28))
    tube(d, [(22, 26), (22, 8), (36, 8), (40, 14)], 2)
    d.line([(23, 8), (35, 8)], fill=C(METAL[4]))
    # chassis rail and body
    panel(d, (8, 27, 50, 35), HULL, True)
    panel(d, (3, 22, 22, 33), ORANGE, True)                    # hood (front is the left)
    d.line([(6, 25), (18, 25)], fill=C(ORANGE[3]))
    d.rectangle([22, 24, 40, 28], fill=C(HULL[2])); d.line([(22, 24), (40, 24)], fill=C(HULL[5]))
    panel(d, (39, 21, 52, 33), ORANGE, True)                   # rear engine pod
    d.rectangle([42, 24, 49, 26], fill=C(ORANGE[1])); d.rectangle([42, 28, 49, 29], fill=C(ORANGE[1]))
    lamp(d, 4, 25)
    d.rectangle([2, 32, 5, 34], fill=C(METAL[2])); d.line([(2, 32), (5, 32)], fill=C(METAL[4]))
    d.line([(28, 28), (36, 28)], fill=C(HULL[1]))
    # near wheels
    wheel_s(d, 14, 33, 7, phase); wheel_s(d, 44, 33, 7, phase)
    outline(b)
    out.alpha_composite(b)
    if not left:
        out = out.transpose(Image.FLIP_LEFT_RIGHT)
        # lamps/light keep top-left light: only the geometry is mirrored, acceptable at this size
    return out


def buggy_frames():
    fr = []
    for phase in (0, 1):
        fr += [front_back(False, phase), side(True, phase), side(False, phase), front_back(True, phase)]
    return fr


# ---------------------------------------------------------------- trial gate
def post(d, cx, lit):
    """One tall post with a cap lamp. lit: 0 amber, 1 green."""
    body = (WARM if not lit else [(30, 96, 52), (52, 150, 80), (92, 214, 128), (150, 238, 170), (214, 255, 224)])
    d.rectangle([cx - 3, 38, cx + 3, 43], fill=C(METAL[2]))                        # footing
    d.line([(cx - 3, 38), (cx + 3, 38)], fill=C(METAL[4]))
    d.line([(cx + 3, 39), (cx + 3, 43)], fill=C(METAL[0]))
    d.rectangle([cx - 2, 12, cx + 2, 38], fill=C(HULL[2]))                         # shaft: lit left, shaded right
    d.line([(cx - 2, 12), (cx - 2, 38)], fill=C(HULL[4]))
    d.line([(cx + 2, 12), (cx + 2, 38)], fill=C(HULL[0]))
    for y in range(18, 36, 6):                                                      # stripes
        d.rectangle([cx - 2, y, cx + 2, y + 2], fill=C(body[2] if not lit else body[1]))
        d.line([(cx - 2, y), (cx - 2, y + 2)], fill=C(body[3]))
    d.rectangle([cx - 4, 8, cx + 4, 13], fill=C(METAL[2]))                          # lamp housing
    d.line([(cx - 4, 8), (cx + 4, 8)], fill=C(METAL[4]))
    d.rectangle([cx - 3, 4, cx + 3, 9], fill=C(body[1]), outline=C(body[0]))
    d.rectangle([cx - 2, 5, cx + 2, 8], fill=C(body[3]))
    d.rectangle([cx - 2, 5, cx, 6], fill=C(body[4]))
    d.point((cx - 2, 5), fill=(255, 255, 255, 255))


def gate(lit):
    out, d = img(32, 48)
    d.ellipse([0, 39, 31, 47], fill=(18, 16, 30, 85))
    g, gd = img(32, 48)
    post(gd, 5, lit); post(gd, 26, lit)
    outline(g)
    out.alpha_composite(g)
    glow = (92, 214, 128) if lit else (252, 188, 70)
    for cx in (5, 26):                                                              # beacon glow
        for r, a in ((6, 36), (4, 70)):
            gl = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
            ImageDraw.Draw(gl).ellipse([cx - r, 6.5 - r, cx + r, 6.5 + r], fill=glow + (a,))
            out.alpha_composite(gl)
    # redraw lamp cores over the glow
    d2 = ImageDraw.Draw(out)
    for cx in (5, 26):
        d2.rectangle([cx - 2, 5, cx + 2, 8], fill=C((150, 238, 170) if lit else WARM[3]))
        d2.rectangle([cx - 2, 5, cx, 6], fill=C((214, 255, 224) if lit else WARM[4]))
        d2.point((cx - 2, 5), fill=(255, 255, 255, 255))
    return out


def contact(buggy, gates, path):
    s = 4
    sheet = Image.new("RGBA", (W * 8 + 8 * 2, H + 48 + 6), (118, 117, 123, 255))
    for i in range(8):
        sheet.alpha_composite(buggy.crop((i * W, 0, i * W + W, H)), (i * (W + 2), 0))
    for i in range(2):
        sheet.alpha_composite(gates.crop((i * 32, 0, i * 32 + 32, 48)), (i * 34, H + 4))
    sheet.resize((sheet.width * s, sheet.height * s), Image.NEAREST).save(path)


def main():
    buggy = strip(buggy_frames())
    gates = strip([gate(0), gate(1)])
    buggy.save(os.path.join(SP, "moon_buggy.png")); print("wrote moon_buggy", buggy.size)
    gates.save(os.path.join(SP, "moon_gate.png")); print("wrote moon_gate", gates.size)
    if len(sys.argv) > 1:
        contact(buggy, gates, sys.argv[1])


if __name__ == "__main__":
    main()
