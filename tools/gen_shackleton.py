#!/usr/bin/env python3
"""Shackleton Rim props (original, CC0). Deterministic.

Run from repo root:  python3 tools/gen_shackleton.py
Writes assets/sprites/shack_rig.png: 2 frames of 32x96 (0 beacon dark, 1 beacon lit): grandmother's ice-core
drill rig, a tripod derrick over a bore pipe with a winch drum, frost on the legs and a cyan beacon.
Light from the top-left, 1px dark outline, base bottom centre about y=92.
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SP = os.path.join(ROOT, "assets", "sprites")
OUT = (22, 28, 38, 255)
ST = [(62, 76, 98), (96, 116, 142), (142, 166, 190), (206, 228, 242)]
CY_OFF = (30, 90, 110, 255)
CY_ON = (120, 240, 255, 255)


def frame(lit):
    im = Image.new("RGBA", (32, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx = 16
    d.rectangle([cx - 11, 88, cx + 11, 92], fill=(150, 168, 186, 255), outline=OUT)
    d.rectangle([cx - 11, 88, cx + 11, 89], fill=(214, 232, 244, 255))
    # tripod legs meeting at the crown
    for sx, col in ((-1, ST[2]), (1, ST[0])):
        d.line([(cx + sx * 10, 88), (cx + sx, 22)], fill=OUT, width=3)
        d.line([(cx + sx * 10, 88), (cx + sx, 22)], fill=col, width=1)
    d.line([(cx, 88), (cx, 22)], fill=OUT, width=3)
    d.line([(cx, 88), (cx, 22)], fill=ST[1], width=1)
    # cross braces with frost
    for y in (40, 56, 72):
        half = 2 + (y - 22) * 8 // 66
        d.line([(cx - half, y), (cx + half, y)], fill=ST[3])
    # winch drum and cable
    d.rectangle([cx + 4, 60, cx + 12, 68], fill=ST[1], outline=OUT)
    d.line([(cx + 4, 62), (cx + 12, 62)], fill=ST[3])
    d.line([(cx + 8, 60), (cx + 2, 24)], fill=OUT)
    # crown pulley and mast whip
    d.ellipse([cx - 3, 18, cx + 3, 24], fill=ST[2], outline=OUT)
    d.line([(cx, 6), (cx, 18)], fill=OUT)
    d.rectangle([cx - 2, 2, cx + 2, 6], fill=CY_ON if lit else CY_OFF, outline=OUT if not lit else None)
    if lit:
        for r, a in ((4, 100), (7, 46)):
            g = Image.new("RGBA", (32, 96), (0, 0, 0, 0))
            ImageDraw.Draw(g).ellipse([cx - r, 4 - r, cx + r, 4 + r], fill=(110, 230, 255, a))
            im = Image.alpha_composite(g, im)
    return im


sheet = Image.new("RGBA", (64, 96), (0, 0, 0, 0))
sheet.paste(frame(False), (0, 0))
sheet.paste(frame(True), (32, 0))
sheet.save(os.path.join(SP, "shack_rig.png"))
print("wrote shack_rig.png")
