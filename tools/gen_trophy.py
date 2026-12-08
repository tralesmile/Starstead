#!/usr/bin/env python3
"""Venue league trophy: a small warm-gold cup on a wooden plinth, 1px dark outline, light from top-left
(original, CC0). Deterministic."""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites", "venue_trophy.png")
PAL = {
    "o": (42, 26, 16, 255),
    "H": (255, 240, 168, 255), "G": (244, 196, 62, 255), "D": (190, 128, 32, 255),
    "l": (188, 132, 76, 255), "w": (150, 100, 56, 255), "d": (100, 62, 34, 255),
    "s": (30, 20, 12, 80), ".": (0, 0, 0, 0),
}
ART = [
    "...oooooooooo...",
    ".oooHHGGGGGDooo.",
    "oGDoHHGGGGGDoGDo",
    "oGooHGGGGGDDooDo",
    "oGooHGGGGGDDooDo",
    ".oDoHGGGGGDDoDo.",
    "..oooHGGGDDooo..",
    "....oHGGDDo.....",
    ".....oHGDo......",
    "......oGo.......",
    "......oGo.......",
    "....ooHGDoo.....",
    "...oHGGGGDDo....",
    "...oooooooooo...",
    "...ollwwwwwdo...",
    "...olwHGGDwdo...",
    "...olwwwwwddo...",
    "..sooooooooooss.",
    "...ssssssssss...",
]
# the stem rows are drawn centred under the 16px bowl
ART[7:13] = [
    ".....oHGDDo.....",
    "......oGDo......",
    "......oGDo......",
    "......oGDo......",
    ".....oHGDDo.....",
    "....oHGGGDDo....",
]
ART[13] = "...oooooooooo..."

im = Image.new("RGBA", (16, len(ART)), (0, 0, 0, 0))
for y, row in enumerate(ART):
    assert len(row) == 16, (y, row)
    for x, ch in enumerate(row):
        im.putpixel((x, y), PAL[ch])
im.save(OUT)
print("wrote venue_trophy %dx%d" % im.size)
