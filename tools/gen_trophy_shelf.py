#!/usr/bin/env python3
"""Festival trophy shelf (wall piece, 32x48): a plank shelf on two brackets; variant N holds N small cups,
one per festival game you have set a best score in (original, CC0). Deterministic."""
import os
from PIL import Image, ImageDraw
from gen_interior import OUT, WOOD, shade, new, save, box

CUPS = [  # (body, shine, shade) one colour per season: seed fair, lantern night, harvest, frost
    ((236, 120, 150), (255, 190, 205), (170, 70, 100)),
    ((244, 196, 62), (255, 240, 168), (190, 128, 32)),
    ((214, 120, 40), (246, 176, 90), (150, 80, 24)),
    ((150, 196, 236), (214, 238, 255), (92, 130, 180)),
]


def cup(d, x, y, col):
    b, h, s = col
    d.rectangle([x + 1, y, x + 5, y + 4], fill=b, outline=OUT)      # bowl
    d.point([x + 2, y + 1], fill=h)
    d.line([x + 5, y + 1, x + 5, y + 3], fill=s)
    d.point([x, y + 1], fill=OUT)                                    # handles
    d.point([x + 6, y + 1], fill=OUT)
    d.rectangle([x + 3, y + 5, x + 3, y + 6], fill=s)               # stem
    d.rectangle([x + 1, y + 7, x + 5, y + 8], fill=WOOD[0])  # plinth


def shelf(n):
    im, d = new(32, 48)
    d.line([3, 31, 29, 31], fill=(42, 26, 16, 70))                   # wall shadow
    box(d, 2, 21, 29, 24, WOOD[1], hi=WOOD[2], lo=WOOD[0])           # board
    for x in (5, 25):
        d.rectangle([x, 25, x + 1, 28], fill=WOOD[0], outline=OUT)   # brackets
    for i in range(n):
        cup(d, 3 + i * 7, 12, CUPS[i])
    save(im, "decor_trophy_%d.png" % n)


if __name__ == "__main__":
    for n in range(5):
        shelf(n)
