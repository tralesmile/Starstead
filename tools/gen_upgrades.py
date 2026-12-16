#!/usr/bin/env python3
"""Farmhouse upgrade decor (original, CC0). int_upgrades.png: 3x2 cells of 32x32.
Columns: hanging pack, pan rack, cellar hatch. Rows: tier 1, tier 2."""
import os
from PIL import Image, ImageDraw
from gen_rooms import OUT, WOOD_DD, WOOD_D, WOOD, WOOD_L, WOOD_LL, STEEL_D, STEEL, STEEL_L, RED_D, RED, CREAM, SPR

COP_D, COP, COP_L = (138, 70, 36), (196, 108, 56), (236, 160, 96)
LEAF_D, LEAF, LEAF_L = (52, 90, 44), (86, 134, 60), (130, 176, 84)


def pack(d, big):
    d.rectangle([14, 3, 17, 5], fill=STEEL, outline=OUT)                      # peg
    d.line([12, 9, 15, 5], fill=WOOD_DD); d.line([19, 9, 16, 5], fill=WOOD_DD)  # strap
    if big:                                                                    # bedroll on top
        d.rounded_rectangle([7, 7, 24, 12], radius=2, fill=LEAF, outline=OUT)
        d.line([9, 8, 22, 8], fill=LEAF_L)
        for x in (11, 20):
            d.line([x, 7, x, 12], fill=WOOD_DD)
    x0, x1, y1 = (7, 24, 29) if big else (9, 22, 24)
    d.rounded_rectangle([x0, 12 if big else 9, x1, y1], radius=4, fill=WOOD, outline=OUT)
    top = 12 if big else 9
    d.rounded_rectangle([x0 + 1, top + 1, x1 - 1, top + 7], radius=3, fill=WOOD_L, outline=WOOD_D)
    d.line([x0 + 3, top + 2, x1 - 3, top + 2], fill=WOOD_LL)
    d.rectangle([15, top + 6, 16, top + 9], fill=(232, 190, 84), outline=OUT)
    if big:                                                                    # side pockets
        for x in (x0 + 1, x1 - 6):
            d.rectangle([x, y1 - 7, x + 5, y1 - 2], fill=WOOD_D, outline=OUT)


def pan(d, x, y, r, base, lit, dark):
    d.line([x, 6, x, y - r], fill=STEEL_D)
    d.rectangle([x - 1, y - r - 3, x, y - r], fill=dark)                       # handle
    d.ellipse([x - r, y - r, x + r, y + r], fill=base, outline=OUT)
    d.ellipse([x - r + 2, y - r + 2, x + r - 2, y + r - 2], outline=dark)
    d.point([x - r + 2, y - 1], fill=lit); d.point([x - r + 3, y - 2], fill=lit)


def rack(d, big):
    d.rectangle([1, 3, 30, 6], fill=WOOD_L, outline=OUT)
    d.line([2, 4, 29, 4], fill=WOOD_LL)
    pan(d, 8, 17, 6, COP, COP_L, COP_D)
    pan(d, 22, 15, 4, COP, COP_L, COP_D)
    if big:
        pan(d, 16, 23, 5, STEEL, STEEL_L, STEEL_D)
        d.line([28, 6, 28, 12], fill=WOOD_DD)                                  # drying herbs
        d.polygon([(28, 11), (24, 22), (28, 20), (31, 23), (30, 13)], fill=LEAF, outline=OUT)
        d.line([27, 15, 27, 19], fill=LEAF_L)
        d.rectangle([27, 11, 29, 12], fill=RED)


def hatch(d, big):
    d.rectangle([3, 8 if big else 6, 24 if big else 28, 27], fill=WOOD_D, outline=OUT)
    x1 = 24 if big else 28
    for y in (12, 17, 22):
        d.line([4, y, x1 - 1, y], fill=WOOD_DD)
        d.line([4, y + 1, x1 - 1, y + 1], fill=WOOD)
    for x in (7, x1 - 4):                                                      # iron bands
        d.rectangle([x, 9, x + 1, 26], fill=STEEL_D)
        d.point([x, 10], fill=STEEL_L); d.point([x, 25], fill=STEEL_L)
    cx = (3 + x1) // 2
    d.ellipse([cx - 3, 15, cx + 3, 21], outline=STEEL_L)
    if big:                                                                    # jars waiting to go down
        for y, c, lit in ((3, RED, (236, 130, 104)), (13, (214, 150, 52), (250, 206, 110)), (22, LEAF, LEAF_L)):
            d.rectangle([25, y + 2, 31, y + 9], fill=c, outline=OUT)
            d.rectangle([26, y, 30, y + 2], fill=CREAM, outline=OUT)
            d.line([27, y + 4, 27, y + 7], fill=lit)


sheet = Image.new("RGBA", (96, 64), (0, 0, 0, 0))
for row in range(2):
    for col, fn in enumerate((pack, rack, hatch)):
        im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        fn(ImageDraw.Draw(im), row == 1)
        sheet.paste(im, (col * 32, row * 32))
sheet.save(os.path.join(SPR, "int_upgrades.png"))
print("wrote int_upgrades")
