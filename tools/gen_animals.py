#!/usr/bin/env python3
"""Animal sprites (original, CC0): chicken, sheep, goat, side view facing right, plus a heart. Deterministic."""
import os
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = (42, 26, 16)
def save(im, n): im.save(os.path.join(ROOT, "assets", "sprites", n)); print("wrote", n)

# chicken: 2 frames (idle, peck) -> 32x16 sheet
im = Image.new("RGBA", (32, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
for f in range(2):
    ox = f * 16; hy = 0 if f == 0 else 3
    d.ellipse([ox+3, 6, ox+12, 13], fill=(246, 240, 226), outline=OUT)      # body
    d.rectangle([ox+3, 8, ox+5, 10], fill=(222, 210, 190))                  # tail shade
    d.ellipse([ox+9, 2+hy, ox+13, 6+hy], fill=(246, 240, 226), outline=OUT)  # head
    d.point((ox+11, 3+hy), fill=OUT)
    d.rectangle([ox+12, 4+hy, ox+14, 4+hy], fill=(240, 170, 40))            # beak
    d.rectangle([ox+10, 1+hy, ox+11, 2+hy], fill=(210, 50, 50))             # comb
    d.line([ox+6, 13, ox+6, 15], fill=(240, 170, 40)); d.line([ox+9, 13, ox+9, 15], fill=(240, 170, 40))
save(im, "chicken.png")

# horse and cow (standing and ridden) live in tools/gen_mount.py

# heart 8x8
im = Image.new("RGBA", (8, 8), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
for p in [(1,1),(2,1),(5,1),(6,1),(0,2),(1,2),(2,2),(3,2),(4,2),(5,2),(6,2),(7,2),(0,3),(1,3),(2,3),(3,3),(4,3),(5,3),(6,3),(7,3),(1,4),(2,4),(3,4),(4,4),(5,4),(6,4),(2,5),(3,5),(4,5),(5,5),(3,6),(4,6)]:
    d.point(p, fill=(235, 70, 90))
d.point((2,2), fill=(255, 170, 180))
save(im, "heart.png")

# sheep: 2 frames -> 44x18 sheet (22x18 each), fluffy wool body, dark face
im = Image.new("RGBA", (44, 18), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
for f in range(2):
    ox = f * 22; wool = (240, 238, 228); wd = (206, 202, 190)
    for cx, cy, r in [(7, 8, 4), (11, 6, 4), (15, 8, 4), (9, 10, 4), (13, 10, 4)]:
        d.ellipse([ox+cx-r, cy-r+2, ox+cx+r, cy+r+2], fill=wool, outline=OUT)
    for cx, cy, r in [(8, 8, 3), (12, 7, 3), (14, 9, 3), (10, 10, 3)]:
        d.ellipse([ox+cx-r, cy-r+2, ox+cx+r, cy+r+2], fill=wool)
    d.point((ox+9, 7), fill=wd); d.point((ox+13, 9), fill=wd)
    d.ellipse([ox+15, 5, ox+20, 11], fill=(86, 70, 60), outline=OUT)               # face
    d.point((ox+18, 7), fill=(240, 240, 240))
    lo = 1 if f else 0
    for lx in (7, 10, 14):
        dx = lo if lx == 7 else -lo
        d.rectangle([ox+lx+dx, 13, ox+lx+dx+1, 16], fill=(86, 70, 60), outline=OUT)
save(im, "sheep.png")

# goat: 2 frames -> 44x18 sheet, lean grey-brown body, curved horns, little beard
im = Image.new("RGBA", (44, 18), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
for f in range(2):
    ox = f * 22; fur = (176, 156, 128); fd = (140, 120, 96); dark = (70, 54, 44)
    d.rectangle([ox+4, 7, ox+16, 13], fill=fur, outline=OUT)                       # body
    d.rectangle([ox+5, 11, ox+15, 12], fill=fd)                                    # belly shade
    d.rectangle([ox+2, 6, ox+4, 8], fill=fur, outline=OUT)                         # tail
    d.polygon([(ox+14, 8), (ox+19, 4), (ox+21, 7), (ox+19, 11), (ox+15, 12)], fill=fur, outline=OUT)   # neck+head
    d.point((ox+19, 6), fill=(30, 20, 14))                                         # eye
    d.line([ox+16, 3, ox+15, 1], fill=(222, 214, 190)); d.line([ox+18, 3, ox+19, 1], fill=(222, 214, 190))   # horns
    d.line([ox+20, 10, ox+20, 12], fill=(236, 230, 216))                           # beard
    lo = 1 if f else 0
    for lx in (5, 8, 12, 15):
        dx = lo if lx in (5, 12) else -lo
        d.rectangle([ox+lx+dx, 13, ox+lx+dx+1, 17], fill=dark, outline=OUT)
save(im, "goat.png")
