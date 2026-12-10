#!/usr/bin/env python3
"""Campfire sprites (original, CC0). Deterministic.
build_campfire.png: 32x32 stone fire ring with crossed split logs and an ember bed (no flames).
campfire_flame.png: 4-frame flicker strip, 16x24 per frame (64x24), base at bottom-centre.
Light from top-left, 1px dark outlines, hard pixels (no anti-aliasing)."""
import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPR = os.path.join(ROOT, "assets", "sprites")
OUT = (42, 26, 16)
STONE_OUT = (34, 34, 40)
STONE = [(78, 80, 88), (108, 110, 118), (138, 140, 146), (170, 172, 176)]
MOSS = [(62, 96, 44), (88, 128, 58)]
WOOD = [(88, 56, 30), (118, 78, 42), (150, 104, 60), (184, 140, 92)]
SPLIT = (206, 170, 120)   # fresh split face
CHAR = [(28, 22, 22), (46, 36, 34), (66, 54, 50)]
EMBER = [(150, 34, 20), (214, 72, 24), (255, 140, 40), (255, 206, 90)]


def stone(im, cx, cy, w, h, rng):
    """Rounded mossy rock, outline + top-left light."""
    px = im.load()
    rx, ry = w / 2.0, h / 2.0
    cells = []
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1.0 and 0 <= x < im.width and 0 <= y < im.height:
                cells.append((x, y, dx, dy))
    inside = {(x, y) for x, y, _, _ in cells}
    for x, y, dx, dy in cells:
        edge = any((x + ox, y + oy) not in inside for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if edge:
            px[x, y] = STONE_OUT + (255,)
            continue
        lit = -dx * 0.6 - dy * 0.8   # top-left light
        if lit > 0.55:
            c = STONE[3]
        elif lit > 0.05:
            c = STONE[2]
        elif lit > -0.45:
            c = STONE[1]
        else:
            c = STONE[0]
        # moss on the top cap
        if dy < -0.25 and rng.random() < 0.45:
            c = MOSS[1] if lit > 0.2 else MOSS[0]
        px[x, y] = c + (255,)


def log(d, x0, y0, x1, y1, rng):
    """Thick split log as a 3px wide line with outline, light top, split face end."""
    d.line([x0, y0, x1, y1], fill=OUT, width=5)
    d.line([x0, y0, x1, y1], fill=WOOD[2], width=3)
    d.line([x0, y0 - 1, x1, y1 - 1], fill=WOOD[3], width=1)
    # bark streaks
    n = max(abs(x1 - x0), abs(y1 - y0))
    for i in range(2, n - 2, 3):
        t = i / n
        x = round(x0 + (x1 - x0) * t); y = round(y0 + (y1 - y0) * t)
        d.point([x, y + 1], fill=WOOD[1])
    # outer end: pale split face
    d.rectangle([x0 - 1, y0 - 1, x0 + 1, y0 + 1], fill=SPLIT, outline=OUT)
    d.point([x0, y0], fill=WOOD[3])


def campfire():
    rng = random.Random(7)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = 16, 23
    rx, ry = 11.5, 6.0
    n = 8
    angles = [math.pi * 2 * i / n + 0.2 + rng.uniform(-0.12, 0.12) for i in range(n)]
    stones = []
    for a in angles:
        sx = cx + math.cos(a) * rx
        sy = cy + math.sin(a) * ry
        w = 7 + rng.choice((-1, 0, 0)); h = 5 + rng.choice((0, 0, 1))
        stones.append((sy, sx, w, h))
    back = [s for s in stones if s[0] <= cy]
    front = [s for s in stones if s[0] > cy]
    # ground shadow / ash bed
    d.ellipse([cx - 10, cy - 5, cx + 10, cy + 5], fill=(40, 34, 30, 110))
    for sy, sx, w, h in sorted(back):
        stone(im, sx, sy, w, h, rng)
    # charred ash bed
    d.ellipse([cx - 7, cy - 4, cx + 7, cy + 4], fill=CHAR[1], outline=CHAR[0])
    for _ in range(14):
        x = cx + rng.randint(-6, 6); y = cy + rng.randint(-3, 3)
        if ((x - cx) / 7.0) ** 2 + ((y - cy) / 4.0) ** 2 < 0.8:
            d.point([x, y], fill=CHAR[2])
    # three crossed logs (teepee seen from above: ends out, tips meet in centre)
    log(d, cx - 7, cy - 3, cx + 1, cy, rng)
    log(d, cx + 7, cy - 3, cx - 1, cy, rng)
    log(d, cx, cy + 4, cx, cy, rng)
    # charred tips + embers in the centre
    for x, y in ((cx - 1, cy - 2), (cx, cy - 2), (cx + 1, cy - 2), (cx, cy - 1), (cx - 2, cy - 1), (cx + 2, cy - 1)):
        d.point([x, y], fill=CHAR[0])
    for x, y in ((cx - 1, cy), (cx + 1, cy), (cx, cy + 1), (cx - 3, cy + 1), (cx + 3, cy + 1), (cx, cy - 1)):
        d.point([x, y], fill=EMBER[0])
    for x, y in ((cx, cy), (cx - 2, cy + 2), (cx + 2, cy + 2), (cx + 1, cy - 1)):
        d.point([x, y], fill=EMBER[1])
    for x, y in ((cx - 1, cy + 1), (cx + 1, cy + 1)):
        d.point([x, y], fill=EMBER[2])
    d.point([cx, cy + 2], fill=EMBER[3])
    for sy, sx, w, h in sorted(front):
        stone(im, sx, sy, w, h, rng)
    return im


FLAME = [(150, 28, 18), (232, 96, 28), (255, 190, 56), (255, 246, 210)]
# per frame: list of tongues (x offset, height, half-width at base, sway)
TONGUES = [
    [(0, 21, 4.4, 1.0), (-2.5, 14, 2.4, -1.0), (2.5, 12, 2.2, 1.5)],
    [(0, 18, 4.4, -1.2), (-2.5, 16, 2.4, -1.5), (2.5, 15, 2.4, 0.8)],
    [(0, 22, 4.6, 0.4), (-2.5, 11, 2.2, -0.6), (2.5, 16, 2.4, 2.0)],
    [(0, 19, 4.2, 1.6), (-2.5, 15, 2.6, -2.0), (2.5, 11, 2.0, 0.6)],
]


def flame_frame(tongues):
    W, H = 16, 24
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    for y in range(H):
        up = H - 1 - y   # 0 at base row
        for x in range(W):
            best = 0.0
            for ox, h, hw, sway in tongues:
                if up > h:
                    continue
                t = up / float(h)
                # teardrop: bulge a bit above base, taper to a point
                width = hw * (1.0 - t) ** 0.8 * (0.85 + 0.6 * math.sin(math.pi * min(1.0, t * 1.6)) * 0.5)
                if up < 2:
                    width *= (0.7, 0.9)[up]   # rounded base
                centre = 7.5 + ox + sway * t * t * 2.0
                dx = abs(x + 0.5 - (centre + 0.5)) - 0.0
                if width <= 0.15:
                    continue
                v = (1.0 - dx / width) * (1.0 - t * 0.55)
                best = max(best, v)
            if best <= 0:
                continue
            if best > 0.72 and up < 6:
                c = FLAME[3]
            elif best > 0.5:
                c = FLAME[2]
            elif best > 0.22:
                c = FLAME[1]
            else:
                c = FLAME[0]
            px[x, y] = c + (255,)
    # despeckle lone pixels, then force a dark-red rim on every edge pixel
    filled = lambda x, y: 0 <= x < W and 0 <= y < H and px[x, y][3] > 0
    for _ in range(2):
        for y in range(H):
            for x in range(W):
                if filled(x, y) and sum(filled(x + a, y + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) <= (0 if y == H - 1 else 1):
                    px[x, y] = (0, 0, 0, 0)
    edge = [(x, y) for y in range(H) for x in range(W) if filled(x, y) and any(
        not filled(x + a, y + b) for a, b in ((1, 0), (-1, 0), (0, -1)))]
    for x, y in edge:
        if px[x, y][:3] in (FLAME[2], FLAME[3]):
            px[x, y] = FLAME[1] + (255,)
        else:
            px[x, y] = FLAME[0] + (255,)
    return im


def flames():
    strip = Image.new("RGBA", (64, 24), (0, 0, 0, 0))
    for i, t in enumerate(TONGUES):
        strip.paste(flame_frame(t), (i * 16, 0))
    return strip


if __name__ == "__main__":
    campfire().save(os.path.join(SPR, "build_campfire.png"))
    print("wrote build_campfire.png")
    flames().save(os.path.join(SPR, "campfire_flame.png"))
    print("wrote campfire_flame.png")
