#!/usr/bin/env python3
"""Kryos Flats landmark (original, CC0). Deterministic.

Run from repo root:  python3 tools/gen_kryos.py
Writes assets/sprites/kryos_spire.png: 2 frames of 32x96 (0 beacon dim, 1 beacon lit): grandmother's relay
spire half-buried in blue ice: slender angular obelisk of ice-crusted metal, a ring of three small dish fins,
a frozen cable coiled at the base, an ice drift on the lit (left) side and a teal-green beacon with a halo.
Light from the top-left, 1px dark outline, base bottom centre about y=92.
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SP = os.path.join(ROOT, "assets", "sprites")
OUT = (12, 20, 46, 255)
MT = [(34, 52, 92, 255), (58, 84, 130, 255), (96, 130, 176, 255), (150, 186, 220, 255)]  # metal dark..light
ICE = [(70, 108, 160, 255), (120, 168, 214, 255), (184, 222, 244, 255), (236, 250, 255, 255)]
BC_OFF = (28, 84, 82, 255)
BC_ON = (77, 255, 204, 255)  # (0.3, 1.0, 0.8)
CX = 16


def poly(d, pts, fill):
    d.polygon(pts, fill=fill, outline=OUT)


def dish(d, x, y, side):
    """Small dish fin: a cupped bowl on a short strut, facing up-and-out."""
    s = side
    d.line([(CX + s * 2, y + 3), (CX + s * 5, y + 1)], fill=OUT, width=1)
    pts = [(CX + s * 4, y - 3), (CX + s * 10, y - 1), (CX + s * 9, y + 2), (CX + s * 5, y + 3)]
    poly(d, pts, MT[2] if s < 0 else MT[1])
    d.line([(CX + s * 5, y - 2), (CX + s * 9, y - 1)], fill=ICE[3] if s < 0 else ICE[2])
    d.point((CX + s * 8, y - 3), fill=OUT)


def frame(lit):
    im = Image.new("RGBA", (32, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # obelisk body: tapering, faceted (left face lit, right face shaded)
    top, bot = 17, 90
    left = [(CX - 2, top), (CX, top), (CX, bot), (CX - 7, bot), (CX - 4, 56)]
    right = [(CX, top), (CX + 2, top), (CX + 4, 56), (CX + 7, bot), (CX, bot)]
    poly(d, left, MT[2])
    poly(d, right, MT[0])
    # pyramidion tip
    poly(d, [(CX - 2, top), (CX, 11), (CX + 2, top)], MT[3])
    d.line([(CX, 12), (CX, top)], fill=MT[1])
    # panel seams and rivets
    for y in range(26, 86, 12):
        w = 2 + (y - top) * 5 // (bot - top)
        d.line([(CX - w + 1, y), (CX + w - 1, y)], fill=MT[0] if y % 24 else OUT)
    for y in (31, 49, 67):
        d.point((CX - 1, y), fill=MT[3])
    # ice crust clinging to the lit edge
    for y, n in ((22, 1), (36, 1), (44, 2), (60, 2), (74, 2)):
        x0 = CX - 2 - (y - top) * 5 // (bot - top)
        d.line([(x0 + 1, y), (x0 + 1, y + 5)], fill=ICE[3])
        d.line([(x0 + 2, y + 1), (x0 + 2, y + 1 + n)], fill=ICE[2])
    # ring of three dish fins (left, right, front-centre)
    dish(d, 0, 36, -1)
    dish(d, 0, 44, 1)
    d.ellipse([CX - 3, 52, CX + 3, 56], fill=MT[1], outline=OUT)
    d.line([(CX - 2, 53), (CX, 53)], fill=ICE[3])
    # beacon housing
    d.rectangle([CX - 2, 6, CX + 2, 10], fill=BC_ON if lit else BC_OFF, outline=OUT)
    d.line([(CX - 1, 7), (CX - 1, 8)], fill=(220, 255, 244, 255) if lit else (60, 130, 126, 255))
    # buried base: ice mound, thicker drift on the lit (left) side
    mound = [(CX - 15, 92), (CX - 14, 87), (CX - 11, 83), (CX - 7, 79), (CX - 3, 80), (CX + 1, 84),
             (CX + 6, 85), (CX + 11, 86), (CX + 15, 90), (CX + 14, 92)]
    poly(d, mound, ICE[1])
    d.polygon([(CX - 14, 91), (CX - 13, 87), (CX - 10, 83), (CX - 7, 80), (CX - 4, 81), (CX - 6, 85), (CX - 9, 90)],
              fill=ICE[2])
    d.line([(CX - 11, 84), (CX - 7, 80), (CX - 4, 81)], fill=ICE[3])
    d.line([(CX + 2, 86), (CX + 10, 88)], fill=ICE[0])
    d.line([(CX - 14, 92), (CX + 14, 92)], fill=ICE[0])
    d.point((CX - 12, 88), fill=ICE[3])
    d.point((CX + 8, 90), fill=ICE[2])
    # frozen cable coil at the base
    for i, (w, y) in enumerate(((12, 88), (9, 85))):
        d.ellipse([CX - w + 2, y - 3, CX + w + 2, y + 3], outline=OUT, width=1)
        d.arc([CX - w + 2, y - 3, CX + w + 2, y + 3], 180, 360, fill=ICE[1])
    d.arc([CX - 11, 79, CX + 13, 87], 20, 160, fill=ICE[2])
    d.line([(CX + 13, 84), (CX + 15, 78)], fill=OUT)  # loose cable end
    d.point((CX + 15, 77), fill=ICE[2])
    if lit:
        for r, a in ((9, 34), (7, 56), (5, 90)):
            g = Image.new("RGBA", (32, 96), (0, 0, 0, 0))
            ImageDraw.Draw(g).ellipse([CX - r, 8 - r, CX + r, 8 + r], fill=(77, 255, 204, a))
            im = Image.alpha_composite(g, im)
        # re-draw the lit beacon core over its halo
        d = ImageDraw.Draw(im)
        d.rectangle([CX - 2, 6, CX + 2, 10], fill=BC_ON, outline=OUT)
        d.line([(CX - 1, 7), (CX - 1, 8)], fill=(220, 255, 244, 255))
    return im


sheet = Image.new("RGBA", (64, 96), (0, 0, 0, 0))
sheet.paste(frame(False), (0, 0))
sheet.paste(frame(True), (32, 0))
sheet.save(os.path.join(SP, "kryos_spire.png"))
print("wrote kryos_spire.png")
