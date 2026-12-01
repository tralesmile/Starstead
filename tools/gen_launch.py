#!/usr/bin/env python3
"""Act 2 finale sprites (original, CC0). Deterministic.

Writes assets/sprites/test_rocket.png (32x104, Vance's small test rocket, base at the bottom centre) and
assets/sprites/claim_tin.png (20x16, grandmother's rusty tin half buried). Light from the top-left, 1px outline.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_vance import img, outline, cyl_shade, shadow, SP, WHITE, RED, STEEL, OUT


def rocket():
    im, d = img(32, 104)
    # fins behind the body
    for side, col in ((-1, RED[2]), (1, RED[1])):
        x = 16 + side * 5
        d.polygon([(x, 70), (x + side * 9, 94), (x + side * 9, 100), (x, 96)], fill=col)
    # body
    for x in range(10, 22):
        d.line([(x, 24), (x, 94)], fill=cyl_shade(x, 10, 21, WHITE))
    # nose cone
    for y in range(3, 24):
        half = max(1, round(6 * ((y - 3) / 21.0) ** 0.62))
        for x in range(16 - half, 16 + half):
            d.point((x, y), fill=cyl_shade(x, 16 - half, 15 + half, RED))
    # bands, seams, rivets
    for y0, h in ((24, 3), (62, 6)):
        for x in range(10, 22):
            d.line([(x, y0), (x, y0 + h - 1)], fill=cyl_shade(x, 10, 21, RED))
    for y in (40, 78):
        d.line([(10, y), (21, y)], fill=WHITE[0])
        for x in (11, 14, 17, 20):
            d.point((x, y + 2), fill=WHITE[0])
    # porthole
    d.ellipse((12, 31, 19, 38), fill=STEEL[2])
    d.ellipse((13, 32, 18, 37), fill=(70, 130, 170, 255))
    d.point((14, 33), fill=(200, 235, 250, 255))
    # the company V
    d.line([(13, 46), (16, 56)], fill=STEEL[1], width=2)
    d.line([(19, 46), (16, 56)], fill=STEEL[1], width=2)
    # middle fin, nozzle
    d.polygon([(15, 76), (17, 76), (17, 98), (15, 98)], fill=RED[2])
    d.polygon([(12, 95), (20, 95), (22, 101), (10, 101)], fill=STEEL[1])
    d.line([(12, 96), (11, 100)], fill=STEEL[3])
    outline(im)
    im.save(os.path.join(SP, "test_rocket.png"))


def tin():
    im, d = img(20, 16)
    d.ellipse((1, 10, 18, 15), fill=(96, 74, 50, 255))          # turned earth
    d.ellipse((3, 11, 15, 14), fill=(122, 96, 64, 255))
    d.rectangle((5, 6, 14, 12), fill=(150, 86, 46, 255))        # rusty tin
    d.rectangle((5, 6, 7, 12), fill=(188, 116, 60, 255))
    d.rectangle((5, 4, 14, 6), fill=(176, 160, 130, 255))       # lid
    d.line([(6, 4), (11, 4)], fill=(222, 206, 170, 255))
    d.rectangle((9, 7, 10, 9), fill=(226, 190, 80, 255))        # clasp
    outline(im)
    im.save(os.path.join(SP, "claim_tin.png"))


if __name__ == "__main__":
    rocket()
    tin()
    print("ok")
