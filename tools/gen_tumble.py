#!/usr/bin/env python3
"""Tumbleweed art (original, CC0): a ball of dry thorn twigs in 8 rotation steps (clockwise, rolling right).
The light stays top-left while the twigs turn. Run from repo root:  python3 tools/gen_tumble.py
Writes assets/sprites/tumbleweed.png 160x20 (8 frames of 20x20, centre at 10,10).
"""
import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(ROOT, "assets", "sprites", "tumbleweed.png")
SIZE, FRAMES, MID = 20, 8, 9.5
OUT = (52, 24, 36, 255)
# back, middle and front twigs, each (shadow side, lit side)
TONES = [((94, 50, 42, 255), (128, 78, 46, 255)),
         ((140, 88, 46, 255), (196, 142, 66, 255)),
         ((190, 138, 66, 255), (250, 218, 128, 255))]


def twigs():
    """Bent twigs from rim to rim: they cross through the middle, so it reads as an airy tangle, not a ring."""
    rng = random.Random(7)
    out = []
    for layer, count in enumerate((7, 6, 5)):
        for i in range(count):
            a = i * math.tau / count + rng.uniform(-0.3, 0.3) + layer * 0.7
            b = a + rng.choice((-1, 1)) * rng.uniform(1.6, 3.0)
            p0 = (rng.uniform(6.6, 8.2) * math.cos(a), rng.uniform(6.6, 8.2) * math.sin(a))
            p2 = (rng.uniform(6.0, 8.2) * math.cos(b), rng.uniform(6.0, 8.2) * math.sin(b))
            bow = rng.uniform(0.2, 1.1)
            mid = ((p0[0] + p2[0]) * 0.5 * bow + rng.uniform(-2.5, 2.5), (p0[1] + p2[1]) * 0.5 * bow + rng.uniform(-2.5, 2.5))
            out.append((layer, [p0, mid, p2]))
    # stray sprigs break the circle so the turning reads
    for a, r in ((0.3, 9.4), (2.5, 9.0), (4.1, 9.6)):
        out.append((1, [(5.0 * math.cos(a - 0.25), 5.0 * math.sin(a - 0.25)), (r * math.cos(a), r * math.sin(a))]))
    return out


def frame(turn):
    im = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ca, sa = math.cos(turn), math.sin(turn)
    for layer, pts in twigs():
        m = Image.new("1", (SIZE, SIZE), 0)
        ImageDraw.Draw(m).line([(round(MID + x * ca - y * sa), round(MID + x * sa + y * ca)) for x, y in pts], fill=1)
        for y in range(SIZE):
            for x in range(SIZE):
                if m.getpixel((x, y)):
                    lit = (x - MID) + (y - MID) * 1.4 < 0.5
                    im.putpixel((x, y), TONES[layer][1 if lit else 0])
    # a dark rim underneath and to the right keeps it readable on orange sand
    src = im.copy()
    for y in range(SIZE):
        for x in range(SIZE):
            if src.getpixel((x, y))[3]:
                continue
            if (y > 0 and src.getpixel((x, y - 1))[3]) or (x > 0 and src.getpixel((x - 1, y))[3] and x > MID):
                im.putpixel((x, y), OUT)
    return im


def main():
    sheet = Image.new("RGBA", (SIZE * FRAMES, SIZE), (0, 0, 0, 0))
    for i in range(FRAMES):
        sheet.paste(frame(math.tau * i / FRAMES), (SIZE * i, 0))
    sheet.save(DEST)


if __name__ == "__main__":
    main()
