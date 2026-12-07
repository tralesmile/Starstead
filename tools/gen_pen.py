#!/usr/bin/env python3
"""Kryos hopper pen art (original, CC0). Run from repo root: python3 tools/gen_pen.py
Writes assets/sprites/frost_pen.png, a 4-frame strip of 32x32 cells:
0 straw floor tile, 1 horizontal frost-wood rail (rail on the bottom half), 2 corner/gate post (tall), 3 heat lamp on a stand.
Light from the top-left, 1px dark outline."""
import os, random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = (34, 28, 40, 255)
WOOD = [(122, 98, 92, 255), (168, 138, 122, 255), (206, 180, 158, 255)]
STRAW = [(172, 150, 98, 255), (206, 184, 118, 255), (232, 212, 150, 255)]
METAL = [(70, 82, 104, 255), (118, 134, 160, 255), (190, 206, 226, 255)]
WARM = (255, 196, 110, 255)

im = Image.new("RGBA", (128, 32), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
rng = random.Random(7)

# 0: straw floor, translucent so the ice shows through at the edges
for y in range(32):
    for x in range(32):
        if rng.random() < 0.55:
            c = rng.choice(STRAW)
            im.putpixel((x, y), (c[0], c[1], c[2], 150))
for _ in range(26):
    x, y = rng.randrange(1, 28), rng.randrange(1, 31)
    c = rng.choice(STRAW[1:])
    d.line([(x, y), (x + rng.randrange(2, 5), y + rng.choice((-1, 0, 1)))], fill=(c[0], c[1], c[2], 230))

# 1: horizontal rail: two bars on 3 posts' worth of span
ox = 32
for by in (12, 21):
    d.rectangle([ox, by, ox + 31, by + 3], fill=WOOD[1], outline=OUT)
    d.line([(ox + 1, by + 1), (ox + 30, by + 1)], fill=WOOD[2])
    d.line([(ox + 1, by + 3), (ox + 30, by + 3)], fill=WOOD[0])
d.rectangle([ox + 14, 9, ox + 17, 26], fill=WOOD[1], outline=OUT)
d.line([(ox + 15, 10), (ox + 15, 25)], fill=WOOD[2])
# 2: tall post with a frosted cap
ox = 64
d.rectangle([ox + 12, 6, ox + 19, 29], fill=WOOD[1], outline=OUT)
d.line([(ox + 13, 7), (ox + 13, 28)], fill=WOOD[2])
d.line([(ox + 18, 7), (ox + 18, 28)], fill=WOOD[0])
d.rectangle([ox + 11, 3, ox + 20, 7], fill=(236, 246, 255, 255), outline=OUT)
# 3: heat lamp on a stand with a warm shade
ox = 96
d.rectangle([ox + 14, 12, ox + 17, 29], fill=METAL[1], outline=OUT)
d.line([(ox + 15, 13), (ox + 15, 28)], fill=METAL[2])
d.rectangle([ox + 10, 28, ox + 21, 30], fill=METAL[0], outline=OUT)
d.polygon([(ox + 8, 12), (ox + 23, 12), (ox + 19, 4), (ox + 12, 4)], fill=METAL[1], outline=OUT)
d.line([(ox + 12, 5), (ox + 19, 5)], fill=METAL[2])
d.ellipse([ox + 12, 11, ox + 19, 15], fill=WARM)
im.save(os.path.join(ROOT, "assets/sprites/frost_pen.png"))
print("wrote frost_pen.png")
