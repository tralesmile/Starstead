#!/usr/bin/env python3
"""Frost hopper (original, CC0): a round, fluffy ice-planet creature with long ears and a stubby tail.
Run from repo root:  python3 tools/gen_hopper.py
Writes assets/sprites/frost_hopper.png: 4 frames of 24x20: 0 sit, 1 stretched mid-hop, 2 sit tamed (teal collar
and a warm glow-spot on the cheek), 3 tamed mid-hop. Light from the top-left, 1px dark outline, feet at y=19.
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = (22, 34, 66, 255)
FUR = [(120, 156, 204, 255), (170, 205, 236, 255), (214, 238, 252, 255), (247, 253, 255, 255)]
EAR = (236, 160, 176, 255)
EYE = (20, 26, 48, 255)
COLLAR = (77, 255, 204, 255)
CHEEK = (255, 190, 120, 255)


def frame(hop, tamed):
    im = Image.new("RGBA", (24, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    lift = 0
    sx = 0 if not hop else 1   # a stretched body when airborne
    top = 7 - sx
    bot = 18 - (2 if hop else 0)
    # ears
    for ex in (8, 14):
        d.rectangle([ex, top - 6, ex + 2, top + 1], fill=FUR[2], outline=OUT)
        d.line([(ex + 1, top - 5), (ex + 1, top)], fill=EAR)
    # body
    d.ellipse([4 - sx, top, 19 + sx, bot], fill=FUR[1], outline=OUT)
    d.ellipse([6, top + 1, 14, top + 6], fill=FUR[3])         # lit top-left
    d.arc([5, top + 2, 18, bot - 1], 20, 150, fill=FUR[0])    # shaded belly line
    # tail tuft
    d.ellipse([19 + sx, bot - 6, 22 + sx, bot - 2], fill=FUR[3], outline=OUT)
    # eyes, nose
    d.point((8, top + 5), fill=EYE)
    d.point((13, top + 5), fill=EYE)
    d.point((10, top + 7), fill=EAR)
    # feet
    if hop:
        d.line([(7, bot + 1), (7, bot + 2)], fill=OUT)
        d.line([(15, bot + 1), (15, bot + 2)], fill=OUT)
    else:
        d.rectangle([6, 18, 9, 19], fill=FUR[0], outline=OUT)
        d.rectangle([14, 18, 17, 19], fill=FUR[0], outline=OUT)
    if tamed:
        d.line([(6, top + 8), (16, top + 8)], fill=COLLAR)
        d.point((16, top + 9), fill=COLLAR)
        d.point((15, top + 6), fill=CHEEK)
    return im


def main():
    sheet = Image.new("RGBA", (96, 20), (0, 0, 0, 0))
    for i, (hop, tamed) in enumerate([(0, 0), (1, 0), (0, 1), (1, 1)]):
        sheet.paste(frame(hop, tamed), (i * 24, 0))
    sheet.save(os.path.join(ROOT, "assets", "sprites", "frost_hopper.png"))
    big = sheet.resize((384, 80), Image.NEAREST)
    big.save("/tmp/hopper_preview.png")


main()
