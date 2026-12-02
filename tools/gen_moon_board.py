#!/usr/bin/env python3
"""Moon price/export board + black-market fence stall (original, CC0). Deterministic.

Run from repo root:  python3 tools/gen_moon_board.py
Writes into assets/sprites/:
  moon_board.png  32x48: steel post frame holding a lit amber screen (order lines + tiny Earth icon). Feet y=44, centre x=16.
  moon_fence.png  64x48: two 32x48 frames. Frame 0 dim green lantern, frame 1 brighter lantern + coin glint.
Light from the top-left; 1px dark outlines.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
from gen_vance import img, outline, shadow, SP, STEEL, YEL

AMBER = [(110, 56, 14), (190, 108, 24), (240, 160, 40), (255, 214, 110)]
GREEN = [(24, 78, 40), (40, 128, 62), (74, 180, 94), (140, 224, 150)]
WOOD = [(48, 36, 32), (70, 52, 42), (96, 72, 56), (124, 96, 72)]
TARP = [(30, 34, 44), (44, 50, 64), (62, 70, 88)]
ORE = [(34, 26, 60), (58, 44, 96), (90, 70, 138), (130, 110, 176)]


def box(d, x0, y0, x1, y1, ramp):
    d.rectangle([x0, y0, x1, y1], fill=ramp[2])
    d.line([(x0, y0), (x1, y0)], fill=ramp[3]); d.line([(x0, y0), (x0, y1)], fill=ramp[3])
    d.line([(x0, y1), (x1, y1)], fill=ramp[0]); d.line([(x1, y0), (x1, y1)], fill=ramp[1])


def board():
    im, d = img(32, 48)
    shadow(d, [4, 41, 28, 47], 70)
    # base plate + two posts
    box(d, 6, 43, 25, 44, STEEL)
    for x0 in (8, 21):
        box(d, x0, 28, x0 + 2, 43, STEEL)
    d.rectangle([8, 36, 23, 37], fill=STEEL[1]); d.line([(8, 36), (23, 36)], fill=STEEL[3])  # cross brace
    # panel housing
    box(d, 3, 4, 28, 31, STEEL)
    d.rectangle([5, 6, 26, 29], fill=STEEL[0])
    # amber screen
    d.rectangle([6, 7, 25, 28], fill=AMBER[0])
    d.rectangle([7, 8, 24, 27], fill=AMBER[1])
    d.line([(7, 8), (24, 8)], fill=AMBER[2])
    # header: Earth icon (blue/green disc) top-left
    d.ellipse([8, 9, 14, 15], fill=(48, 110, 200, 255), outline=(20, 50, 120, 255))
    d.rectangle([10, 10, 11, 11], fill=(70, 170, 90, 255)); d.rectangle([11, 12, 12, 14], fill=(70, 170, 90, 255))
    d.point((9, 10), fill=(150, 200, 255, 255))
    d.line([(16, 11), (23, 11)], fill=AMBER[3]); d.line([(16, 13), (21, 13)], fill=AMBER[2])
    d.line([(8, 17), (23, 17)], fill=AMBER[0])
    # order lines: label + price
    for i, y in enumerate((19, 22, 25)):
        d.line([(8, y), (8 + 5 + (i * 3) % 4, y)], fill=AMBER[3])
        d.line([(17, y), (17 + 2 + (i * 2) % 3, y)], fill=AMBER[2])
        d.point((23, y), fill=YEL)
    # glass glare
    d.line([(24, 9), (24, 12)], fill=AMBER[3])
    # status lamps on housing top
    d.point((5, 5), fill=GREEN[3]); d.point((27, 5), fill=AMBER[3])
    outline(im)
    return im


def crate(d, x0, y0, x1, y1):
    box(d, x0, y0, x1, y1, WOOD)
    d.line([(x0 + 1, y0 + 2), (x1 - 1, y0 + 2)], fill=WOOD[0])      # plank seam
    d.line([(x0 + 1, y1 - 2), (x1 - 1, y1 - 2)], fill=WOOD[0])
    d.line([(x0 + 1, y0 + 1), (x0 + 1, y1 - 1)], fill=WOOD[1])      # slat


def fence(bright):
    im, d = img(32, 48)
    shadow(d, [2, 41, 30, 47], 80)
    # stacked crates
    crate(d, 3, 34, 15, 44)
    crate(d, 16, 36, 28, 44)
    crate(d, 7, 25, 19, 34)
    # tarp draped over the back-right with a sagging edge
    d.polygon([(14, 20), (29, 24), (29, 36), (24, 33), (20, 37), (17, 31), (13, 28)], fill=TARP[1])
    d.line([(14, 20), (29, 24)], fill=TARP[2]); d.line([(14, 20), (13, 28)], fill=TARP[2])
    d.line([(17, 31), (20, 37)], fill=TARP[0]); d.line([(24, 33), (29, 36)], fill=TARP[0])
    d.line([(18, 24), (18, 29)], fill=TARP[0]); d.line([(23, 26), (23, 31)], fill=TARP[0])
    # ilmenite chunks on top (dark blue-purple)
    for (x0, y0, x1, y1) in ((8, 21, 12, 24), (12, 22, 15, 24), (10, 19, 13, 21)):
        d.rectangle([x0, y0, x1, y1], fill=ORE[1])
        d.line([(x0, y0), (x1, y0)], fill=ORE[3]); d.line([(x0, y1), (x1, y1)], fill=ORE[0])
    d.point((11, 20), fill=ORE[2]); d.point((9, 22), fill=ORE[2])
    # lantern hanging from a hook on the tarp corner
    d.line([(5, 22), (5, 26)], fill=STEEL[1])
    d.rectangle([3, 26, 7, 26], fill=STEEL[2])
    g = GREEN[3] if bright else GREEN[1]
    d.rectangle([3, 27, 7, 31], fill=GREEN[1] if not bright else GREEN[2])
    d.rectangle([4, 28, 6, 30], fill=g)
    d.rectangle([3, 32, 7, 32], fill=STEEL[1])
    if bright:
        for p in ((2, 29), (8, 29), (5, 25)):
            d.point(p, fill=(74, 180, 94, 150))
    # coin glint on the crate edge
    if bright:
        d.ellipse([22, 33, 25, 36], fill=YEL, outline=(150, 100, 20, 255))
        d.point((22, 33), fill=(255, 250, 210, 255))
        d.line([(21, 31), (21, 31)], fill=(255, 250, 210, 255)); d.point((26, 32), fill=(255, 250, 210, 255))
        d.point((24, 31), fill=(255, 250, 210, 255))
    else:
        d.point((23, 35), fill=(150, 100, 20, 255))
    outline(im)
    return im


def main():
    os.makedirs(SP, exist_ok=True)
    board().save(os.path.join(SP, "moon_board.png"))
    sheet = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    sheet.paste(fence(False), (0, 0)); sheet.paste(fence(True), (32, 0))
    sheet.save(os.path.join(SP, "moon_fence.png"))
    print("wrote moon_board.png, moon_fence.png")


if __name__ == "__main__":
    main()
