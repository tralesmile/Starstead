#!/usr/bin/env python3
"""Tycho Ridge props (original, CC0). Deterministic.

Run from repo root:  python3 tools/gen_tycho.py
Writes assets/sprites/tycho_mast.png: 2 frames of 32x96 (0 beacon dark, 1 beacon lit), a lattice radio mast
with a small dish, base bottom centre about y=92. Light from the top-left, 1px dark outline.
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SP = os.path.join(ROOT, "assets", "sprites")
OUT = (26, 26, 32, 255)
ST = [(70, 74, 86), (104, 110, 124), (150, 156, 168), (196, 200, 208)]
RED_OFF = (110, 30, 30, 255)
RED_ON = (255, 96, 70, 255)


def frame(lit):
    im = Image.new("RGBA", (32, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx = 16
    # concrete foot
    d.rectangle([cx - 9, 88, cx + 9, 92], fill=(138, 138, 132, 255), outline=OUT)
    d.rectangle([cx - 9, 88, cx + 9, 89], fill=(172, 172, 164, 255))
    # tapering lattice: two legs and diagonal braces
    for y in range(12, 88):
        half = 2 + (y - 12) * 5 // 76
        d.point((cx - half, y), fill=ST[2])
        d.point((cx + half, y), fill=ST[0])
        d.point((cx - half - 1, y), fill=OUT)
        d.point((cx + half + 1, y), fill=OUT)
    for k, y in enumerate(range(14, 86, 8)):
        half = 2 + (y - 12) * 5 // 76
        half2 = 2 + (y + 8 - 12) * 5 // 76
        a, b = ((cx - half, y), (cx + half2, y + 8)) if k % 2 == 0 else ((cx + half, y), (cx - half2, y + 8))
        d.line([a, b], fill=ST[1])
        d.line([(cx - half, y), (cx + half, y)], fill=ST[3])
    # dish facing right, tilted up
    d.pieslice([cx - 3, 30, cx + 11, 44], 300, 60, fill=ST[3], outline=OUT)
    d.line([(cx + 2, 37), (cx + 9, 33)], fill=OUT)
    # top whip and beacon
    d.line([(cx, 4), (cx, 12)], fill=OUT)
    d.rectangle([cx - 1, 2, cx + 1, 4], fill=RED_ON if lit else RED_OFF, outline=OUT if not lit else None)
    if lit:
        for r, a in ((3, 90), (5, 45)):
            glow = Image.new("RGBA", (32, 96), (0, 0, 0, 0))
            ImageDraw.Draw(glow).ellipse([cx - r, 3 - r, cx + r, 3 + r], fill=(255, 90, 60, a))
            im = Image.alpha_composite(glow, im)
    return im


sheet = Image.new("RGBA", (64, 96), (0, 0, 0, 0))
sheet.paste(frame(False), (0, 0))
sheet.paste(frame(True), (32, 0))
sheet.save(os.path.join(SP, "tycho_mast.png"))
print("wrote tycho_mast.png")
