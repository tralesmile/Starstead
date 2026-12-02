#!/usr/bin/env python3
"""Vance Aerospace customs checkpoint + CLEARED/SEIZED stamps (original, CC0). Deterministic.

Run from repo root:  python3 tools/gen_customs.py
Writes into assets/sprites/:
  customs_booth.png   128x64: two 64x64 frames. Frame 0 (x=0) barrier arm DOWN across the front, frame 1 (x=64)
                      arm UP ~60 degrees. Feet at y=60, centred x=32 in each frame.
  customs_stamps.png  96x24: two 48x24 frames. Frame 0 green CLEARED stamp, frame 1 red SEIZED stamp (slightly rotated).
Light from the top-left; 1px dark outlines like the rest of the props.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw
from gen_vance import img, outline, shadow, SP, STEEL, WHITE, RED, YEL, CONC

GLASS = [(18, 28, 40), (30, 46, 62), (52, 76, 96)]
AMBER = [(150, 80, 20), (240, 160, 40), (255, 214, 110)]
GREEN = [(24, 78, 40), (40, 128, 62), (74, 180, 94), (140, 224, 150)]
HAZ_D = (36, 34, 40, 255)

F3 = {  # 3x5 glyphs for the sign plate
    "C": "111100100100111", "U": "101101101101111", "S": "111100111001111",
    "T": "111010010010010", "O": "111101101101111", "M": "101111111101101",
}
F5 = {  # 5x7 glyphs for the stamps
    "C": "01110100011000010000100001000101110", "L": "10000100001000010000100001000011111",
    "E": "11111100001000011110100001000011111", "A": "01110100011000111111100011000110001",
    "R": "11110100011000111110101001001010001", "D": "11110100011000110001100011000111110",
    "S": "01111100001000001110000010000111110", "I": "01110001000010000100001000010001110",
    "Z": "11111000010001000100010001000011111",
}


def text(d, s, x, y, font, w, h, col, gap=1):
    for ch in s:
        g = font[ch]
        for i, b in enumerate(g):
            if b == "1":
                d.point((x + i % w, y + i // w), fill=col)
        x += w + gap
    return x


def box(d, x0, y0, x1, y1, ramp, rim=0):
    """Shaded block: light top/left edge, dark bottom/right edge."""
    d.rectangle([x0, y0, x1, y1], fill=ramp[2])
    d.line([(x0, y0), (x1, y0)], fill=ramp[3]); d.line([(x0, y0), (x0, y1)], fill=ramp[3])
    d.line([(x0, y1), (x1, y1)], fill=ramp[1]); d.line([(x1, y0), (x1, y1)], fill=ramp[1])


def booth(up):
    im, d = img(64, 64)
    shadow(d, [4, 55, 50, 63], 70)
    # hazard-stripe base plinth
    for x in range(6, 40):
        d.line([(x, 54), (x, 59)], fill=YEL if ((x + 2) // 4) % 2 == 0 else HAZ_D)
    d.line([(6, 54), (39, 54)], fill=(255, 224, 110, 255)); d.line([(6, 59), (39, 59)], fill=(30, 28, 34, 255))
    # concrete body
    box(d, 8, 22, 37, 53, CONC)
    for y in (30, 38, 46):  # panel seams
        d.line([(9, y), (36, y)], fill=CONC[1])
    d.line([(22, 22), (22, 29)], fill=CONC[1])
    # steel roof slab with overhang
    d.rectangle([5, 16, 40, 21], fill=STEEL[2])
    d.line([(5, 16), (40, 16)], fill=STEEL[4]); d.line([(5, 17), (40, 17)], fill=STEEL[3])
    d.line([(5, 21), (40, 21)], fill=STEEL[0]); d.line([(40, 17), (40, 20)], fill=STEEL[1])
    # sign plate CUSTOMS (3x5 glyphs, 6 letters -> 23px)
    d.rectangle([10, 23, 35, 29], fill=STEEL[0])
    d.rectangle([11, 24, 34, 28], fill=(34, 62, 112, 255))
    d.line([(11, 24), (34, 24)], fill=(60, 96, 156, 255))
    gx = 12
    for i, ch in enumerate("CUSTOMS"):
        g = F3[ch]
        c = WHITE[4] if i % 2 == 0 else (190, 214, 255, 255)
        for k, b in enumerate(g):
            if b == "1":
                d.point((gx + k % 3, 24 + k // 3), fill=c)
        gx += 3
    # window: dark glass with faint lit desk
    d.rectangle([11, 32, 33, 44], fill=STEEL[0])
    d.rectangle([12, 33, 32, 43], fill=GLASS[0])
    d.rectangle([12, 33, 32, 36], fill=GLASS[1])
    d.line([(13, 34), (18, 34)], fill=GLASS[2]); d.line([(13, 35), (15, 35)], fill=GLASS[2])  # glare
    d.rectangle([13, 40, 31, 43], fill=(96, 74, 46, 255))             # desk top
    d.line([(13, 40), (31, 40)], fill=(166, 130, 78, 255))
    d.rectangle([24, 38, 27, 39], fill=AMBER[2])                       # desk lamp glow
    d.point((25, 37), fill=(120, 100, 60, 255))
    d.rectangle([16, 38, 19, 39], fill=(70, 100, 120, 255))            # monitor
    d.line([(12, 44), (32, 44)], fill=STEEL[4])                         # sill
    # door
    d.rectangle([29, 46, 35, 53], fill=STEEL[1]); d.line([(29, 46), (35, 46)], fill=STEEL[3])
    d.line([(29, 46), (29, 53)], fill=STEEL[3]); d.point((34, 50), fill=YEL)
    # amber beacon on roof
    d.rectangle([9, 14, 15, 15], fill=STEEL[1])
    d.ellipse([9, 8, 15, 15], fill=AMBER[1], outline=AMBER[0])
    d.rectangle([11, 10, 12, 12], fill=AMBER[2]); d.point((10, 10), fill=(255, 244, 190, 255))
    # flag on the roof's right end: pole + red/white pennant
    d.line([(37, 4), (37, 15)], fill=STEEL[3])
    d.point((37, 3), fill=YEL)
    for yy in range(5, 10):
        for xx in range(38, 46):
            off = int(round(math.sin((xx - 38) * 0.9) * 0.6))
            if yy - 5 + off < 0 or yy - 5 + off > 4:
                continue
            d.point((xx, yy), fill=RED[2] if (yy - 5) < 3 else RED[1])
    d.line([(38, 5), (44, 5)], fill=RED[3])
    d.line([(38, 8), (42, 8)], fill=WHITE[3])
    # barrier post at the right
    d.rectangle([48, 42, 55, 59], fill=STEEL[2])
    d.line([(48, 42), (48, 59)], fill=STEEL[4]); d.line([(55, 42), (55, 59)], fill=STEEL[0])
    d.line([(48, 59), (55, 59)], fill=STEEL[0])
    for y in range(52, 59):
        d.line([(49, y), (54, y)], fill=YEL if ((y // 2) % 2 == 0) else HAZ_D)
    d.rectangle([47, 40, 56, 43], fill=STEEL[3]); d.line([(47, 40), (56, 40)], fill=STEEL[4])
    d.ellipse([50, 44, 53, 47], fill=RED[2], outline=RED[0])  # pivot light
    # barrier arm: red/white stripes, pivot (51,41)
    px, py = 51.5, 41.5
    if up:
        ang, ln = math.radians(60), 22
        ex, ey = px + math.cos(ang) * ln, py - math.sin(ang) * ln
    else:
        ex, ey = px - 46, py + 1
    arm = []
    n = int(max(abs(ex - px), abs(ey - py))) * 2
    thick = 2
    for i in range(n + 1):
        t = i / n
        x, y = px + (ex - px) * t, py + (ey - py) * t
        stripe = int(t * 11) % 2 == 0
        col = RED[2] if stripe else WHITE[3]
        dk = RED[0] if stripe else WHITE[0]
        for ty in range(-thick, thick + 1):
            yy = int(round(y)) + ty if not up else int(round(y))
            xx = int(round(x)) if not up else int(round(x)) + ty
            c = col if ty < thick else dk
            if ty == -thick:
                c = RED[3] if stripe else WHITE[4]
            d.point((xx, yy), fill=c)
    # counterweight stub behind pivot
    if up:
        d.rectangle([52, 41, 56, 44], fill=STEEL[1])
    else:
        d.rectangle([56, 38, 60, 44], fill=STEEL[1]); d.line([(56, 38), (60, 38)], fill=STEEL[3])
    outline(im)
    return im


def stamp(word, ramp, ang):
    im, d = img(48, 24)
    ink = ramp[2]
    d.rectangle([0, 1, 47, 22], outline=ink)
    d.rectangle([2, 3, 45, 20], outline=ink)
    w = len(word) * 6 - 1
    x = 24 - w // 2
    text(d, word, x, 8, F5, 5, 7, ink, 1)
    # worn-ink speckle (deterministic)
    for k in range(12):
        px_, py_ = (k * 17 + 5) % 46 + 1, (k * 11 + 3) % 20 + 2
        if im.getpixel((px_, py_))[3] > 0 and k % 2 == 0:
            d.point((px_, py_), fill=(0, 0, 0, 0))
    r = im.rotate(ang, resample=Image.NEAREST, expand=False)
    # slight shadowless outline-free stamp look; keep hard alpha
    px = r.load()
    for y in range(24):
        for x2 in range(48):
            if px[x2, y][3] < 128:
                px[x2, y] = (0, 0, 0, 0)
            else:
                px[x2, y] = px[x2, y][:3] + (255,)
    return r


def main():
    os.makedirs(SP, exist_ok=True)
    sheet = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
    sheet.paste(booth(False), (0, 0)); sheet.paste(booth(True), (64, 0))
    sheet.save(os.path.join(SP, "customs_booth.png"))
    st = Image.new("RGBA", (96, 24), (0, 0, 0, 0))
    st.paste(stamp("CLEARED", GREEN, 3), (0, 0))
    st.paste(stamp("SEIZED", RED, -3), (48, 0))
    st.save(os.path.join(SP, "customs_stamps.png"))
    print("wrote customs_booth.png, customs_stamps.png")


if __name__ == "__main__":
    main()
