#!/usr/bin/env python3
"""Loose street furniture sheet, 6 frames of 24x24 (original, CC0). Deterministic.
0 cone, 1 cone on its side, 2 bin, 3 bin on its side, 4 crate, 5 crate tipped. Ground line at y=21 for upright ones.
Also litter.png: 6 frames of 8x8, two poses each of crumpled paper, a drinks can and an apple core."""
import os
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = (36, 24, 20)
ORANGE = [(158, 62, 20), (214, 92, 24), (242, 122, 36), (255, 164, 74)]
WHITE = [(176, 180, 186), (228, 230, 226), (255, 255, 250)]
BIN = [(34, 62, 56), (50, 92, 80), (72, 122, 102), (116, 166, 138)]
WOOD = [(110, 70, 38), (138, 90, 52), (170, 116, 66), (204, 150, 88)]

def new():
    im = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)

def cone():
    im, d = new()
    d.polygon([(5, 19), (18, 19), (20, 22), (3, 22)], fill=ORANGE[1], outline=OUT)
    d.polygon([(10, 5), (13, 5), (17, 19), (6, 19)], fill=ORANGE[2], outline=OUT)
    d.polygon([(9, 10), (14, 10), (15, 14), (8, 14)], fill=WHITE[1])
    d.line([(14, 10), (15, 14)], fill=WHITE[0])
    d.line([(10, 7), (8, 18)], fill=ORANGE[3])
    d.line([(13, 7), (15, 18)], fill=ORANGE[0])
    d.point([(9, 11), (9, 12)], fill=WHITE[2])
    d.line([(5, 20), (17, 20)], fill=ORANGE[3])
    return im

def cone_side():
    im, d = new()
    d.polygon([(2, 16), (17, 11), (17, 21), (2, 18)], fill=ORANGE[2], outline=OUT)
    d.polygon([(8, 15), (12, 13), (12, 20), (8, 19)], fill=WHITE[1])
    d.line([(4, 16), (15, 12)], fill=ORANGE[3])
    d.line([(4, 18), (15, 20)], fill=ORANGE[0])
    d.polygon([(17, 9), (20, 9), (21, 22), (18, 22)], fill=ORANGE[1], outline=OUT)
    return im

def trash_bin():
    im, d = new()
    d.polygon([(6, 8), (18, 8), (17, 22), (7, 22)], fill=BIN[2], outline=OUT)
    for x in (10, 13, 15):
        d.line([(x, 10), (x, 20)], fill=BIN[1])
    d.line([(8, 10), (8, 20)], fill=BIN[3])
    d.line([(16, 10), (16, 20)], fill=BIN[0])
    d.line([(8, 20), (16, 20)], fill=BIN[0])
    d.rounded_rectangle([4, 4, 20, 8], radius=2, fill=BIN[2], outline=OUT)
    d.line([(6, 5), (17, 5)], fill=BIN[3])
    d.rectangle([10, 2, 14, 4], fill=BIN[1], outline=OUT)
    return im

def bin_side():
    im, d = new()
    d.polygon([(4, 12), (18, 11), (18, 22), (4, 21)], fill=BIN[2], outline=OUT)
    for y in (15, 18):
        d.line([(6, y), (16, y)], fill=BIN[1])
    d.line([(6, 13), (16, 13)], fill=BIN[3])
    d.line([(6, 20), (16, 20)], fill=BIN[0])
    d.ellipse([16, 11, 21, 22], fill=(22, 30, 28), outline=OUT)
    d.point([(18, 19), (19, 17)], fill=WHITE[1])
    d.ellipse([1, 19, 7, 23], fill=BIN[3], outline=OUT)   # the lid, popped off
    return im

def crate(tipped):
    im, d = new()
    if tipped:
        d.polygon([(4, 11), (16, 8), (20, 19), (8, 22)], fill=WOOD[2], outline=OUT)
        d.line([(6, 13), (18, 18)], fill=WOOD[0])
        d.line([(5, 12), (15, 9)], fill=WOOD[3])
        d.line([(9, 20), (15, 10)], fill=WOOD[1], width=2)
        return im
    d.rectangle([4, 7, 19, 22], fill=WOOD[2], outline=OUT)
    d.rectangle([5, 8, 18, 11], fill=WOOD[3])
    d.line([(5, 12), (18, 12)], fill=OUT)
    d.line([(6, 20), (17, 14)], fill=WOOD[1], width=2)
    d.line([(5, 21), (18, 21)], fill=WOOD[0])
    for x in (6, 16):
        d.line([(x, 13), (x, 21)], fill=WOOD[0])
    d.point([(6, 9), (17, 9), (6, 19), (17, 19)], fill=(190, 190, 196))
    return im

frames = [cone(), cone_side(), trash_bin(), bin_side(), crate(False), crate(True)]
sheet = Image.new("RGBA", (24 * len(frames), 24), (0, 0, 0, 0))
for i, f in enumerate(frames):
    sheet.paste(f, (i * 24, 0))
sheet.save(os.path.join(ROOT, "assets/sprites/street_props.png"))
print("wrote street_props.png")

# litter that bursts from a knocked-over bin: . clear, k outline, others from the palette
PAL = {"k": OUT, "w": WHITE[1], "h": WHITE[2], "s": WHITE[0], "r": (196, 54, 46), "R": (238, 100, 78), "m": (150, 156, 166),
       "g": (232, 214, 158), "G": (190, 166, 108), "a": (178, 44, 40), "l": (92, 140, 56)}
LITTER = [
    ["........", "..kkk...", ".khhwk..", "khwswwk.", "kwwwswk.", ".kswwk..", "..kkk...", "........"],  # paper, crumpled
    ["........", "...kkkk.", "..khhwk.", ".khsswk.", ".kwwswk.", "kwsswk..", "kkkkk...", "........"],  # paper, a torn sheet
    ["........", ".kkkkk..", ".kmhmk..", ".kRRrk..", ".khwsk..", ".kRrrk..", ".kmmmk..", ".kkkkk.."],  # can, upright
    ["........", "........", ".kkkkkk.", "kmRRwRmk", "khrrwrmk", "kmrrwrmk", ".kkkkkk.", "........"],  # can, rolling
    ["....l...", "...kk...", ".kaaaak.", "..kggk..", "..kgGk..", "..kggk..", ".kaaaak.", "..kkkk.."],  # apple core, upright
    ["........", "........", "kk....kk", "kakkkkak", "kaggGgak", "kakkkkak", "kk....kk", "........"],  # apple core, flat
]
litter = Image.new("RGBA", (8 * len(LITTER), 8), (0, 0, 0, 0))
for i, rows in enumerate(LITTER):
    for y, row in enumerate(rows):
        for x, ch in enumerate(row[:8]):
            if ch != ".":
                litter.putpixel((i * 8 + x, y), PAL[ch] + (255,))
litter.save(os.path.join(ROOT, "assets/sprites/litter.png"))
print("wrote litter.png")
