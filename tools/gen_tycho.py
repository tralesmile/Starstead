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


# ---- tycho_cliff.png: 2 frames of 64x64, jagged basalt ridge outcrop, base y~60, light from the top-left ----
BASE_Y = 60
STRATA = [(176, 160, 138), (150, 134, 116), (128, 114, 100), (162, 146, 124), (118, 104, 92), (140, 124, 108)]


def _profile(points):
    """Piecewise-linear top-edge heights for x=3..60 from (x, y) control points, plus small deterministic jitter."""
    top = {}
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        for x in range(x0, x1 + 1):
            t = (x - x0) / max(1, x1 - x0)
            top[x] = round(y0 + (y1 - y0) * t)
    for x in top:
        top[x] += ((x * 7 + x // 3 * 5) % 3) - 1 if x not in (3, 60) else 0
        top[x] = min(top[x], BASE_Y - 6)
    return top


def _shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c) + (255,)


def cliff_frame(variant):
    if variant == 0:
        pts = [(3, 52), (8, 40), (12, 44), (17, 28), (21, 33), (26, 20), (30, 14), (34, 24), (38, 22),
               (43, 34), (47, 30), (52, 42), (56, 48), (60, 55)]
        cracks = [[(26, 26), (28, 33), (27, 40), (29, 48)], [(40, 36), (38, 43), (41, 50)],
                  [(14, 46), (16, 52), (15, 57)], [(51, 46), (49, 52)]]
    else:
        pts = [(3, 54), (7, 36), (10, 16), (13, 15), (16, 30), (20, 38), (25, 32), (29, 36), (34, 28),
               (39, 33), (44, 40), (49, 36), (54, 46), (60, 56)]
        cracks = [[(11, 24), (12, 32), (11, 40), (13, 48)], [(31, 40), (33, 46), (32, 54)],
                  [(45, 44), (43, 50), (46, 56)], [(22, 44), (20, 50)]]
    top = _profile(pts)
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    px = im.load()
    for x in range(3, 61):
        for y in range(top[x], BASE_Y + 1):
            # tilted strata bands, thickness varies by band
            v = y + (x - 3) // 5 + (3 if x > 30 else 0)
            band = (v // 5) % len(STRATA)
            f = 1.12 - 0.5 * (x - 3) / 57  # lit left, shadow right
            slope = top[x] - top[x - 1] if x > 3 else 0
            if slope < 0:
                f += 0.10  # facing up-left
            elif slope > 0 and y - top[x] < 7:
                f -= 0.12  # facing right/down
            if y - top[x] < 2:
                f += 0.20  # sunlit top edge
            if v % 5 == 0:
                f -= 0.22  # dark bedding line between strata
            if y > BASE_Y - 3:
                f -= 0.15  # contact shadow with the ground
            px[x, y] = _shade(STRATA[band], f)
    # lit left rim on steep west faces
    for x in range(4, 61):
        if top[x - 1] - top[x] >= 2:
            for y in range(top[x], top[x - 1]):
                px[x, y] = _shade((214, 198, 170), 1.0)
    # dark cracks
    d = ImageDraw.Draw(im)
    for c in cracks:
        d.line(c, fill=(44, 38, 40, 255))
    # 1px outline around the silhouette
    base = im.copy()
    bp = base.load()
    for y in range(64):
        for x in range(64):
            if bp[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < 64 and 0 <= ny < 64 and bp[nx, ny][3] and bp[nx, ny] != OUT:
                        px[x, y] = OUT
                        break
    return im


cliff = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
cliff.paste(cliff_frame(0), (0, 0))
cliff.paste(cliff_frame(1), (64, 0))
cliff.save(os.path.join(SP, "tycho_cliff.png"))
print("wrote tycho_cliff.png")
