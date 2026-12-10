#!/usr/bin/env python3
"""Child sprite sheet for the festival children Pip and Wren (original, CC0).

Run from repo root:  python3 tools/gen_kids.py
Writes assets/sprites/kids.png and a 4x preview to /tmp/kids_preview.png.

Reuses the lit-surface helpers of tools/gen_player_hd.py (Layer, Canvas with inner contours and
1px outline, top-left Light, ellipse/segment shading) but draws a child figure: ~31 px tall, a big
round head (~40% of the height), a round body and short limbs.

Layout matches one npcs.png outfit block per kid: 8 columns (idle, 6 walk, throw wind-up) x
4 rows (down, left, up, right), frames 32x48, feet bottom at y=46, body centred at x=16.
Kids stacked: Pip (rows 0-3), Wren (rows 4-7). scripts/kid_look.gd mirrors the order.
"""
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_player_hd as g  # noqa: E402
from gen_player_hd import Layer, Canvas, Light, ellipse, segment, rect, quant, YY, XX, PX, PY  # noqa: E402

ROOT = g.ROOT
OUT = os.path.join(ROOT, "assets", "sprites", "kids.png")
PREVIEW = "/tmp/kids_preview.png"
FW, FH, GROUND = g.FW, g.FH, g.GROUND
R = g.ramp

SKIN = R("#7a4634", "#c08060", "#dca27c", "#eebe98", "#fad6b4")
KIDS = [
    dict(name="Pip", style="messy", dress=False,
         hair=R("#4a1606", "#8e300c", "#c44e14", "#e8701e", "#ff9a3c"),      # ginger
         top=R("#4a3206", "#a87a10", "#dca818", "#f6cc30", "#ffe878"),       # yellow raincoat
         bottom=R("#141e3a", "#24407a", "#3460a8", "#4a80cc"),               # blue shorts
         shoe=R("#1a1a1e", "#34343c", "#4c4c58", "#666674"),
         trim=R("#3a2a10", "#6e5e48", "#c8c0b0", "#f4f0e8")),                # coat buttons
    dict(name="Wren", style="pigtails", dress=True,
         hair=R("#0c0604", "#1e100a", "#301a10", "#462818", "#5c3622"),      # near-black brown
         top=R("#0c2a16", "#1a5a2c", "#24803a", "#36a24c", "#5cc46a"),       # green dress
         bottom=R("#0c2a16", "#1a5a2c", "#24803a", "#36a24c"),               # skirt hem shade
         shoe=R("#3a0a0a", "#8a1a16", "#c42a20", "#ec5040"),                 # red shoes
         trim=R("#3a0a10", "#a02838", "#e05060", "#ff90a0")),                # hair ties
]


def set_palette(k):
    g.PAL = {
        "skin": SKIN, "hair": k["hair"], "top": k["top"], "bottom": k["bottom"], "shoe": k["shoe"],
        "trim": k["trim"], "eye": R("#1e1210", "#1e1210", "#fff8ec"), "blush": R("#a04848", "#e88a7c", "#f2a092"),
        "sock": R("#6e6a62", "#c8c2b4", "#eeeae0"),
    }
    g.MATS = list(g.PAL)
    g.MI = {m: i for i, m in enumerate(g.MATS)}


HEAD_CY = 21.5    # head 15..28 (13 px of a ~31 px child)
HIP = 37
SH_Y = 30


# ---------------------------------------------------------------- front / back
def legs_front(cv, L, k, s, b, back):
    for side in (-1, 1):
        lift = max(0.0, s * side) * 2.0      # the leg swinging forward lifts its foot
        lift = int(round(lift))
        lay = Layer()
        x = 16 + side * 2.5 - 0.5 * side
        foot = GROUND - lift
        top = HIP + b
        m, dx, dy, nz = segment((x, top), (x, foot - 1.5), 1.7)
        m &= (YY >= top) & (YY <= foot - 2)
        if k["dress"]:
            lay.paint(m, "skin", quant(L.dot(dx, -0.1, nz), 1, 3))
            lay.paint(m & (YY >= foot - 3), "sock", quant(L.dot(dx, 0, nz), 1, 2))
        else:
            lay.paint(m & (YY <= top + 2), "bottom", quant(L.dot(dx, -0.1, nz), 1, 3))
            lay.paint(m & (YY > top + 2), "skin", quant(L.dot(dx, -0.1, nz), 1, 3))
        sm = rect(int(x) - 1 - (1 if side < 0 else 0), foot - 1, int(x) + 1 + (0 if side < 0 else 1) - (0 if side < 0 else 0), foot)
        sm |= rect(int(x) - 1, foot - 2, int(x) + 1, foot - 2)
        sdx = (PX - (x + 0.5)) / 2.2
        ss = quant(L.dot(sdx, -0.3, np.sqrt(np.clip(1 - sdx ** 2, 0, 1))), 1, 3)
        if back:
            ss = np.where(YY == foot, 1, ss)
        lay.paint(sm, "shoe", ss)
        cv.comp(lay)


def body_front(cv, L, k, b, back):
    lay = Layer()
    cy = 33.6 + b
    m, dx, dy, nz = ellipse(16.0, cy, 5.6, 5.0)
    m &= YY >= SH_Y - 1 + b
    m |= rect(11, SH_Y + b, 20, HIP - 1 + b) & ~(rect(11, SH_Y + b, 11, SH_Y + b) | rect(20, SH_Y + b, 20, SH_Y + b))
    s = quant(L.dot(dx, np.clip(dy, -0.6, 0.5), np.maximum(nz, 0.3)), 1, 4, -0.2, 0.95)
    lay.paint(m, "top", s)
    if k["dress"]:     # flared skirt
        sk = np.zeros_like(m)
        for i, y in enumerate(range(HIP - 2 + b, HIP + 3 + b)):
            sk |= rect(11 - (i + 1) // 2, y, 20 + (i + 1) // 2, y)
        sdx = (PX - 16) / 7.5
        ss = quant(L.dot(sdx, 0.1, np.sqrt(np.clip(1 - sdx ** 2, 0.05, 1))), 1, 4, -0.25, 0.9)
        ss = np.where((YY == HIP + 2 + b), np.maximum(1, ss - 1), ss)
        for fx in (13, 18):
            ss = np.where(rect(fx, HIP + b, fx, HIP + 2 + b), np.maximum(1, ss - 1), ss)
        lay.paint(sk, "top", ss)
        if not back:   # white collar
            for x in (14, 15, 16, 17):
                lay.put(x, SH_Y + b, "sock", 2 if x < 16 else 1)
    else:              # raincoat: hem, centre seam, buttons; shorts peek below
        lay.paint(rect(11, HIP - 1 + b, 20, HIP - 1 + b), "top", 1)
        if not back:
            for y in range(SH_Y + 1 + b, HIP - 1 + b):
                lay.put(15, y, "top", 1)
            for y in (32, 35):
                lay.put(16, y + b, "trim", 3)
            lay.put(14, SH_Y + b, "top", 2); lay.put(17, SH_Y + b, "top", 2)   # collar points
        sh = rect(12, HIP + b, 19, HIP + 1 + b)
        lay.paint(sh, "bottom", np.where(XX < 16, 3, 2))
        lay.put(15, HIP + 1 + b, "bottom", 1); lay.put(16, HIP + 1 + b, "bottom", 1)
    cv.comp(lay)


def arm_front(cv, L, side, swing, b, raised=False):
    lay = Layer()
    sx = 16 + side * 5.6
    sy = SH_Y + 1.2 + b
    if raised:
        hand = (16 + side * 4.5, 15.5 + b)
        elbow = (16 + side * 7.5, 23.0 + b)
        for p0, p1 in (((sx, sy), elbow), (elbow, hand)):
            m, dx, dy, nz = segment(p0, p1, 1.4)
            lay.paint(m, "top", quant(L.dot(dx, dy, nz), 1, 4, -0.3, 0.9))
        hm, hdx, hdy, hnz = ellipse(hand[0], hand[1] - 0.8, 1.5, 1.5)
        lay.paint(hm, "skin", quant(L.dot(hdx, hdy, hnz), 1, 4, -0.3, 0.9))
        cv.comp(lay)
        return
    hx = sx + side * 0.8
    hy = sy + 4.6 + swing
    m, dx, dy, nz = segment((sx, sy), (hx, hy), 1.45)
    lay.paint(m, "top", quant(L.dot(dx, dy * 0.3 - 0.2, nz), 1, 4, -0.3, 0.9))
    hm, hdx, hdy, hnz = ellipse(hx, hy + 1.5, 1.5, 1.5)
    lay.paint(hm, "skin", quant(L.dot(hdx, hdy, hnz), 1, 4, -0.3, 0.9))
    cv.comp(lay)


def hair_mass(lay, L, m, dx, dy, nz):
    lay.paint(m, "hair", quant(L.dot(dx, dy, nz), 1, 4, -0.15, 0.95))
    # clustered locks: darker right edge every 3 px
    for y in range(FH):
        for x in range(FW):
            if m[y, x] and lay.mat[y, x] == g.MI["hair"] and x % 3 == 2 and lay.sh[y, x] > 1 and y > 17:
                lay.sh[y, x] -= 1


def pigtails(lay, L, b, sides=(-1, 1), y=23.0, reach=8.6):
    for side in sides:
        cx = 16 + side * reach
        m, dx, dy, nz = ellipse(cx, y + b, 2.2, 2.9)
        lay.paint(m, "hair", quant(L.dot(dx, dy, nz), 1, 4, -0.15, 0.95))
        tx = int(round(16 + side * (reach - 2.4)))
        lay.put(tx, y - 1 + b, "trim", 3); lay.put(tx, y + b, "trim", 2)


def messy_tufts(lay, b, back=False):
    pts = [(10, 16), (12, 14), (15, 13), (16, 13), (19, 14), (21, 16), (22, 18), (9, 18)]
    for (x, y) in pts:
        lay.put(x, y + b, "hair", 3 if x < 16 else 2)
    lay.put(13, 14 + b, "hair", 4); lay.put(14, 14 + b, "hair", 4)


def head_front(cv, L, k, b):
    lay = Layer()
    cy = HEAD_CY + b
    if k["style"] == "pigtails":
        pigtails(lay, L, b)
    m, dx, dy, nz = ellipse(16.0, cy, 7.0, 6.9)
    hair_mass(lay, L, m & (YY <= cy - 1.5), dx, dy, nz)
    fm, fdx, fdy, fnz = ellipse(16.0, cy + 1.2, 6.2, 5.6)
    face = fm & (YY >= cy - 2.5)
    lay.paint(face, "skin", quant(L.dot(fdx * 0.8, fdy, fnz), 1, 4, -0.15, 0.9))
    # fringe
    if k["style"] == "messy":
        fr = {11: 2, 12: 1, 13: 2, 14: 1, 15: 0, 16: 1, 17: 2, 18: 1, 19: 2, 20: 1}
    else:
        fr = {x: (1 if 12 <= x <= 19 else 2) for x in range(10, 22)}
        fr[15] = 0; fr[16] = 0   # centre parting
    for x, d in fr.items():
        for y in range(int(cy - 3), int(cy - 2) + d):
            lay.put(x, y, "hair", 3 if x < 16 else 2)
    for x in (9, 22):
        for y in range(int(cy - 3), int(cy + 1)):
            lay.put(x, y, "hair", 2 if x == 9 else 1)
    if k["style"] == "messy":
        messy_tufts(lay, b)
    # big eyes with a catch-light
    ey = int(cy + 1)
    for ex in (12, 18):
        lay.put(ex, ey, "eye", 2); lay.put(ex + 1, ey, "eye", 1)
        lay.put(ex, ey + 1, "eye", 1); lay.put(ex + 1, ey + 1, "eye", 1)
    lay.put(13 if True else 0, ey - 1, "skin", 4)
    # cheeks, tiny nose, smile
    lay.put(11, ey + 2, "blush", 1); lay.put(20, ey + 2, "blush", 1)
    lay.put(15, ey + 2, "skin", 2)
    lay.put(15, ey + 3, "blush", 0); lay.put(16, ey + 3, "blush", 0)
    cv.comp(lay)


def head_back(cv, L, k, b):
    lay = Layer()
    cy = HEAD_CY + b
    if k["style"] == "pigtails":
        pigtails(lay, L, b)
    m, dx, dy, nz = ellipse(16.0, cy, 7.0, 6.9)
    hair_mass(lay, L, m & (YY <= cy + 5), dx, np.clip(dy, -1, 0.6), nz)
    for x in range(14, 18):
        lay.put(x, int(cy + 6), "skin", 2 if x < 16 else 1)
    if k["style"] == "messy":
        messy_tufts(lay, b, True)
        for (x, y) in ((11, 27), (14, 27), (18, 27), (20, 26)):
            lay.put(x, y + b, "hair", 2)
    else:
        for y in range(int(cy - 6), int(cy + 4)):
            lay.put(16, y, "hair", 1)   # parting
    cv.comp(lay)


def draw_front(L, k, s, b, back, raised=False):
    cv = Canvas()
    legs_front(cv, L, k, 0 if raised else s, b, back)
    body_front(cv, L, k, b, back)
    if raised:
        arm_front(cv, L, -1, 0, b)
    else:
        arm_front(cv, L, -1, -s * 1.0, b)
        arm_front(cv, L, 1, s * 1.0, b)
    (head_back if back else head_front)(cv, L, k, b)
    if raised:   # snowball/lantern hand up beside the head
        arm_front(cv, L, 1, 0, b, raised=True)
    cv.outline()
    return cv


# ---------------------------------------------------------------- side (faces right)
def leg_side(cv, L, k, fx, lift, b, far):
    lay = Layer()
    hx = 16.0 + (-0.5 if far else 0.5)
    foot = GROUND - lift
    m, dx, dy, nz = segment((hx, HIP + b), (16 + fx, foot - 1.5), 1.7)
    m &= YY <= foot - 2
    sh = quant(L.dot(dx, -0.1, nz), 1, 3)
    if far:
        sh = np.maximum(1, sh - 1)
    if k["dress"]:
        lay.paint(m, "skin", sh)
        lay.paint(m & (YY >= foot - 3), "sock", np.minimum(sh, 2))
    else:
        lay.paint(m & (YY <= HIP + 2 + b), "bottom", sh)
        lay.paint(m & (YY > HIP + 2 + b), "skin", sh)
    x = int(round(16 + fx))
    sm = rect(x - 1, foot - 2, x + 1, foot) | rect(x + 2, foot - 1, x + 2, foot)
    sdx = (PX - (x + 0.5)) / 2.4
    ss = quant(L.dot(sdx, -0.3, np.sqrt(np.clip(1 - sdx ** 2, 0, 1))), 1, 3)
    if far:
        ss = np.maximum(1, ss - 1)
    lay.paint(sm, "shoe", ss)
    cv.comp(lay)


def body_side(cv, L, k, b):
    lay = Layer()
    m, dx, dy, nz = ellipse(16.0, 33.6 + b, 4.6, 5.0)
    m |= rect(13, SH_Y + b, 19, HIP - 1 + b) & ~rect(19, SH_Y + b, 19, SH_Y + b) & ~rect(13, SH_Y + b, 13, SH_Y + b)
    lay.paint(m, "top", quant(L.dot(dx, np.clip(dy, -0.6, 0.5), np.maximum(nz, 0.3)), 1, 4, -0.2, 0.95))
    if k["dress"]:
        sk = np.zeros_like(m)
        for i, y in enumerate(range(HIP - 2 + b, HIP + 3 + b)):
            sk |= rect(12 - (i + 1) // 2, y, 19 + (i + 1) // 2, y)
        sdx = (PX - 16) / 6.5
        ss = quant(L.dot(sdx, 0.1, np.sqrt(np.clip(1 - sdx ** 2, 0.05, 1))), 1, 4, -0.25, 0.9)
        ss = np.where(YY == HIP + 2 + b, np.maximum(1, ss - 1), ss)
        lay.paint(sk, "top", ss)
        lay.put(18, SH_Y + b, "sock", 2); lay.put(17, SH_Y + b, "sock", 2)
    else:
        lay.paint(rect(12, HIP - 1 + b, 19, HIP - 1 + b), "top", 1)
        lay.put(19, 32 + b, "trim", 3); lay.put(19, 35 + b, "trim", 3)
        lay.paint(rect(13, HIP + b, 18, HIP + 1 + b), "bottom", 2)
        # hood bunched at the back of the collar
        hm, hdx, hdy, hnz = ellipse(12.5, SH_Y + 0.5 + b, 2.0, 1.6)
        lay.paint(hm, "top", quant(L.dot(hdx, hdy, hnz), 1, 4, -0.2, 0.95))
    cv.comp(lay)


def arm_side(cv, L, swing, b, far, raised=False):
    lay = Layer()
    sx, sy = 16.0 + (-0.5 if far else 0.0), SH_Y + 1.3 + b
    if raised:   # release: arm up and forward, hand at head height in front (where SnowToss.KID_HAND
        elbow = (23.0, 25.0 + b)   # and LanternFloat.KID_LAUNCH put the ball / lantern); drawn
        hand = (25.0, 16.5 + b)    # under the head so the face stays visible
        for p0, p1 in (((sx, sy), elbow), (elbow, hand)):
            m, dx, dy, nz = segment(p0, p1, 1.4)
            lay.paint(m, "top", quant(L.dot(dx, dy, nz), 1, 4, -0.3, 0.9))
        hm, hdx, hdy, hnz = ellipse(hand[0], hand[1] - 0.6, 1.5, 1.5)
        lay.paint(hm, "skin", quant(L.dot(hdx, hdy, hnz), 1, 4, -0.3, 0.9))
        cv.comp(lay)
        return
    hx, hy = sx + swing * 2.6, sy + 4.6 - abs(swing) * 0.6
    m, dx, dy, nz = segment((sx, sy), (hx, hy), 1.45)
    sh = quant(L.dot(dx, dy * 0.3 - 0.2, nz), 1, 4, -0.3, 0.9)
    lay.paint(m, "top", np.maximum(1, sh - 1) if far else sh)
    hm, hdx, hdy, hnz = ellipse(hx + 0.3 * swing, hy + 1.4, 1.5, 1.5)
    hs = quant(L.dot(hdx, hdy, hnz), 1, 4, -0.3, 0.9)
    lay.paint(hm, "skin", np.maximum(1, hs - 1) if far else hs)
    cv.comp(lay)


def head_side(cv, L, k, b):
    lay = Layer()
    cy = HEAD_CY + b
    if k["style"] == "pigtails":
        pigtails(lay, L, b, sides=(-1,), y=23.5, reach=7.6)
    m, dx, dy, nz = ellipse(15.8, cy, 6.8, 6.9)
    hm = m & ((YY <= cy - 2.5) | (XX <= 14))
    hair_mass(lay, L, hm, dx, dy, nz)
    face = m & ~hm
    face |= rect(22, int(cy), 22, int(cy) + 2)   # round cheek/nose bump
    fdx = (PX - 16.5) / 7.0
    fdy = (PY - (cy + 1)) / 6.0
    lay.paint(face, "skin", quant(L.dot(fdx * 0.6, fdy, np.sqrt(np.clip(1 - fdx ** 2 * 0.3 - fdy ** 2 * 0.5, 0.05, 1))), 1, 4, -0.25, 0.8))
    # fringe falling forward
    for x in range(15, 22):
        lay.put(x, int(cy - 2), "hair", 3 if x < 19 else 2)
    if k["style"] == "messy":
        for (x, y) in ((9, 18), (10, 16), (12, 14), (15, 13), (18, 14), (21, 16), (22, 18), (8, 21)):
            lay.put(x, y + b, "hair", 3 if x < 16 else 2)
        lay.put(22, int(cy - 1), "hair", 2)
    else:
        lay.put(21, int(cy - 1), "hair", 2)
    ey = int(cy + 1)
    lay.put(19, ey, "eye", 2); lay.put(20, ey, "eye", 1)
    lay.put(19, ey + 1, "eye", 1); lay.put(20, ey + 1, "eye", 1)
    lay.put(18, ey + 2, "blush", 1)
    lay.put(21, ey + 3, "blush", 0)
    lay.put(14, ey, "skin", 3); lay.put(14, ey + 1, "skin", 2)   # ear
    lay.put(13, ey + 1, "skin", 1)
    cv.comp(lay)


def draw_side(L, k, s, c, b, raised=False):
    cv = Canvas()
    # far leg/arm first
    if raised:
        leg_side(cv, L, k, -2.0, 0, 0, True)
        arm_side(cv, L, 0.8, b, True)
        leg_side(cv, L, k, 2.0, 0, 0, False)
    else:
        la = 1 if c < -0.3 and abs(s) < 0.9 else 0
        lb = 1 if c > 0.3 and abs(s) < 0.9 else 0
        leg_side(cv, L, k, -2.6 * s, lb, b, True)
        arm_side(cv, L, s * 0.9, b, True)
        leg_side(cv, L, k, 2.6 * s, la, b, False)
    body_side(cv, L, k, b)
    if raised:
        arm_side(cv, L, 0, b, False, raised=True)
    head_side(cv, L, k, b)
    if not raised:
        arm_side(cv, L, -s * 0.9, b, False)
    cv.outline()
    return cv


# ---------------------------------------------------------------- sheet
def pose(col):
    """(swing s, its derivative c, bob b, raised) for sheet column col."""
    if col == 0:
        return 0.0, 0.0, 0, False
    if col == 7:
        return 0.0, 0.0, 0, True
    p = (col - 1) / 6.0 * 2 * math.pi + math.pi / 2
    s, c = math.sin(p), math.cos(p)
    return s, c, (1 if abs(s) > 0.95 else 0), False


def kid_block(k):
    set_palette(k)
    block = Image.new("RGBA", (FW * 8, FH * 4), (0, 0, 0, 0))
    for row, d in enumerate(("down", "left", "up", "right")):
        for col in range(8):
            s, c, b, raised = pose(col)
            if d in ("down", "up"):
                im = draw_front(Light(), k, s, b, d == "up", raised).image()
            else:
                L = Light(mirror=d == "left")
                im = draw_side(L, k, s, c, b, raised).image()
                if d == "left":
                    im = im.transpose(Image.FLIP_LEFT_RIGHT)
            block.paste(im, (col * FW, row * FH))
    return block


def main():
    blocks = [kid_block(k) for k in KIDS]
    sheet = Image.new("RGBA", (FW * 8, FH * 4 * len(blocks)), (0, 0, 0, 0))
    for i, b in enumerate(blocks):
        sheet.paste(b, (0, i * FH * 4))
    sheet.save(OUT)
    print("wrote", os.path.relpath(OUT, ROOT), sheet.size)
    s = 4
    pv = Image.new("RGBA", (sheet.width * s, sheet.height * s), (96, 150, 72, 255))
    pv.alpha_composite(sheet.resize((sheet.width * s, sheet.height * s), Image.NEAREST))
    pv.save(PREVIEW)
    print("preview", PREVIEW)


if __name__ == "__main__":
    main()
