#!/usr/bin/env python3
"""The spring oak: assets/sprites/tree_oak.png with clusters of blossom on the lit leaves (tree_oak_blossom.png).
Only paints over leaf pixels, so the outline and silhouette stay those of the summer tree."""
import os, random
from PIL import Image

HERE = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")
PINK = (255, 184, 209, 255)
PALE = (255, 224, 235, 255)
WHITE = (255, 248, 242, 255)
SHADE = (196, 104, 140, 255)
EYE = (250, 214, 92, 255)


def is_leaf(p):
    r, g, b, a = p
    return a > 200 and g > 70 and g > b * 1.3 and g >= r * 0.92


def main():
    src = Image.open(os.path.join(HERE, "tree_oak.png")).convert("RGBA")
    out = src.copy()
    rnd = random.Random(31)
    w, h = src.size
    spots = [(x, y) for y in range(3, h - 3) for x in range(3, w - 3) if is_leaf(src.getpixel((x, y)))]
    rnd.shuffle(spots)
    placed = []

    def put(x, y, col):
        if is_leaf(src.getpixel((x, y))):
            out.putpixel((x, y), col)

    for x, y in spots:
        if len(placed) >= 58:
            break
        lit = src.getpixel((x, y))[1] / 255.0          # brighter leaves (top left) carry more flowers
        if rnd.random() > lit * lit * 1.4:
            continue
        if any((x - a) ** 2 + (y - b) ** 2 < 30 for a, b in placed):
            continue
        placed.append((x, y))
        head = PALE if lit > 0.62 else PINK
        for dx, dy in ((-1, 0), (1, 0), (0, -1)):
            put(x + dx, y + dy, head)
        put(x, y + 1, SHADE)
        put(x - 1, y - 1, WHITE if rnd.random() < 0.5 else head)
        put(x, y, EYE if rnd.random() < 0.6 else WHITE)
        if rnd.random() < 0.5:                          # a bud or two beside the head
            put(x + rnd.choice((-3, 3)), y + rnd.choice((-1, 1, 2)), PINK)
    out.save(os.path.join(HERE, "tree_oak_blossom.png"))
    print("blossom heads:", len(placed))


if __name__ == "__main__":
    main()
