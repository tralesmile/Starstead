#!/usr/bin/env python3
"""Home decor sprites (original, CC0). Deterministic. Same style as gen_interior.py:
3/4 top-down view, light from top-left, 1px dark outline, warm palette."""
import math
import os
import random

from PIL import Image, ImageDraw

from gen_interior import (OUT, WOOD, IRON, RED, BLUE, GREEN, HAY, SKY, SPR,
                          shade, new, save, box, shadow)

TEAL = [(38, 98, 100), (56, 134, 132), (104, 180, 168)]
CREAM = [(204, 180, 130), (234, 214, 166), (250, 236, 200)]
GOLD = [(166, 118, 40), (222, 178, 70), (250, 220, 120)]
GINGER = [(168, 86, 32), (218, 128, 48), (244, 170, 82)]


def rug_round():
    im, d = new(64, 64)
    rings = [(31, TEAL[1]), (27, CREAM[1]), (23, TEAL[0]), (18, TEAL[2]), (14, CREAM[1]),
             (9, TEAL[1]), (4, CREAM[2])]
    for i, (r, c) in enumerate(rings):
        d.ellipse([32 - r, 32 - r, 31 + r, 31 + r], fill=c, outline=OUT if i == 0 else shade(c, 0.68))
    # braid dashes around each band
    for i, (r, c) in enumerate(rings[:-1]):
        mid = (r + rings[i + 1][0]) / 2.0
        n = max(8, int(2 * math.pi * mid / 4))
        for k in range(n):
            a = 2 * math.pi * k / n + i * 0.2
            for step, f in ((0.0, 1.2), (1.2 / mid, 0.82)):
                x = 31.5 + mid * math.cos(a + step)
                y = 31.5 + mid * math.sin(a + step)
                d.point([int(round(x)), int(round(y))], fill=shade(c, f))
    d.point([31, 31], fill=TEAL[0])
    d.point([32, 32], fill=TEAL[0])
    d.point([32, 31], fill=TEAL[1])
    d.point([31, 32], fill=TEAL[1])
    save(im, "decor_rug_round.png")


def rug_runner():
    im, d = new(96, 32)
    # fringe at both short ends
    for y in range(5, 28, 3):
        for x0, x1 in ((1, 6), (89, 94)):
            d.line([x0, y, x1, y], fill=CREAM[1])
            d.line([x0, y + 1, x1, y + 1], fill=(110, 70, 38, 170))
    box(d, 6, 3, 89, 28, RED[1])
    d.rectangle([9, 6, 86, 25], fill=CREAM[1], outline=RED[0])
    d.rectangle([11, 8, 84, 23], fill=RED[1], outline=RED[0])
    for x in range(13, 83, 4):  # border stitches
        d.point([x, 4 + 1], fill=GOLD[1])
        d.point([x, 26], fill=GOLD[1])
    for cx in (23, 47, 71):  # diamond medallions
        d.polygon([(cx, 9), (cx + 9, 15), (cx + 9, 16), (cx, 22), (cx - 9, 16), (cx - 9, 15)],
                  fill=TEAL[1], outline=CREAM[2])
        d.polygon([(cx, 12), (cx + 4, 15), (cx + 4, 16), (cx, 19), (cx - 4, 16), (cx - 4, 15)],
                  fill=GOLD[1], outline=TEAL[0])
        d.rectangle([cx - 1, 15, cx, 16], fill=RED[0])
    for x in (35, 59):
        d.rectangle([x - 1, 14, x, 17], fill=CREAM[1])
    save(im, "decor_rug_runner.png")


def painting():
    im, d = new(32, 48)
    # hanging wire + nail
    d.line([10, 8, 16, 4], fill=IRON[0])
    d.line([16, 4, 22, 8], fill=IRON[0])
    d.point([16, 3], fill=IRON[3])
    d.line([3, 31, 30, 31], fill=(42, 26, 16, 70))  # wall shadow
    d.line([30, 10, 30, 31], fill=(42, 26, 16, 70))
    box(d, 2, 8, 29, 30, GOLD[1], hi=GOLD[2], lo=GOLD[0])
    d.rectangle([5, 11, 26, 27], fill=SKY[0], outline=OUT)
    for y in range(12, 18):
        d.line([6, y, 25, y], fill=SKY[0] if y < 15 else SKY[1])
    d.rectangle([20, 13, 22, 15], fill=(255, 232, 130))  # sun
    d.polygon([(6, 21), (12, 14), (18, 21)], fill=(110, 124, 160))  # mountain
    d.polygon([(10, 16), (12, 14), (14, 16), (12, 17)], fill=SKY[2])
    d.polygon([(6, 20), (11, 18), (19, 21), (25, 18), (25, 26), (6, 26)], fill=GREEN[1])
    d.polygon([(6, 25), (14, 22), (25, 24), (25, 26), (6, 26)], fill=GREEN[0])
    d.line([17, 22, 20, 22], fill=BLUE[2])
    d.line([15, 23, 18, 23], fill=BLUE[2])
    d.rectangle([8, 20, 9, 23], fill=(40, 66, 40))  # pine
    d.point([8, 19], fill=(40, 66, 40))
    save(im, "decor_painting.png")


def clock():
    im, d = new(32, 48)
    d.line([24, 10, 24, 40], fill=(42, 26, 16, 70))
    # crown
    d.polygon([(8, 5), (16, 1), (23, 5)], fill=WOOD[2], outline=OUT)
    d.point([15, 3], fill=GOLD[2])
    d.point([16, 3], fill=GOLD[2])
    box(d, 7, 5, 24, 23, WOOD[2])
    d.ellipse([9, 7, 22, 20], fill=CREAM[2], outline=OUT)
    for x, y in ((15, 8), (16, 8), (15, 19), (16, 19), (10, 13), (21, 13)):
        d.point([x, y], fill=WOOD[0])
    d.line([15, 13, 15, 10], fill=OUT)  # minute hand
    d.line([15, 13, 19, 14], fill=OUT)  # hour hand
    d.point([15, 13], fill=RED[1])
    # pendulum case
    box(d, 10, 23, 21, 38, WOOD[1])
    d.rectangle([12, 25, 19, 36], fill=(70, 44, 28), outline=OUT)
    d.line([15, 25, 17, 31], fill=GOLD[0])
    d.ellipse([15, 30, 19, 34], fill=GOLD[1], outline=GOLD[0])
    d.point([16, 31], fill=GOLD[2])
    d.line([13, 26, 13, 29], fill=(150, 130, 110))  # glass glint
    d.polygon([(10, 39), (21, 39), (16, 43), (15, 43)], fill=WOOD[2], outline=OUT)
    save(im, "decor_clock.png")


def fish():
    im, d = new(32, 48)
    # shield plaque
    shield = [(3, 7), (28, 7), (29, 9), (29, 21), (24, 27), (17, 31), (14, 31), (7, 27), (2, 21), (2, 9)]
    d.polygon([(x + 1, y + 1) for x, y in shield], fill=(42, 26, 16, 70))
    d.polygon(shield, fill=WOOD[1], outline=OUT)
    d.line([4, 8, 27, 8], fill=WOOD[3])
    d.line([3, 9, 3, 20], fill=WOOD[3])
    d.line([28, 10, 28, 20], fill=WOOD[0])
    # tail, fins, body (head to the left)
    d.polygon([(22, 16), (30, 10), (28, 16), (30, 22)], fill=GREEN[1], outline=OUT)
    d.polygon([(11, 13), (16, 8), (20, 13)], fill=GREEN[0], outline=OUT)
    d.polygon([(13, 20), (18, 24), (19, 19)], fill=GREEN[0], outline=OUT)
    d.ellipse([2, 11, 24, 21], fill=GREEN[2], outline=OUT)
    d.line([8, 12, 19, 12], fill=GREEN[0])
    d.line([6, 17, 21, 17], fill=(232, 130, 120))  # pink stripe
    d.line([7, 19, 18, 19], fill=CREAM[2])
    d.line([8, 20, 16, 20], fill=CREAM[1])
    for x, y in ((12, 14), (15, 15), (18, 14), (20, 16)):
        d.point([x, y], fill=GREEN[0])
    d.line([9, 13, 9, 19], fill=GREEN[1])  # gill
    d.rectangle([5, 14, 6, 15], fill=OUT)
    d.point([5, 14], fill=(255, 255, 255))
    d.line([3, 17, 5, 17], fill=OUT)  # mouth
    # brass name plate
    d.rectangle([11, 26, 20, 28], fill=GOLD[1], outline=OUT)
    d.line([13, 27, 18, 27], fill=GOLD[0])
    save(im, "decor_fish.png")


def flowers():
    im, d = new(32, 40)
    shadow(d, 7, 39, 25)
    # stand: pedestal then round top
    box(d, 14, 29, 17, 37, WOOD[1])
    d.ellipse([9, 35, 22, 38], fill=WOOD[1], outline=OUT)
    d.ellipse([5, 26, 26, 33], fill=WOOD[1], outline=OUT)
    d.ellipse([5, 24, 26, 30], fill=WOOD[3], outline=OUT)
    # stems + leaves
    for x, y in ((9, 10), (16, 6), (23, 11), (12, 14), (20, 15)):
        d.line([16, 20, x, y], fill=GREEN[0])
    for pts in ([(15, 18), (7, 15), (11, 19)], [(17, 18), (25, 16), (21, 20)],
                [(15, 16), (13, 10), (17, 14)]):
        d.polygon(pts, fill=GREEN[1], outline=GREEN[0])
    # vase
    d.polygon([(12, 18), (19, 18), (21, 22), (20, 27), (11, 27), (10, 22)], fill=BLUE[1], outline=OUT)
    d.rectangle([12, 17, 19, 18], fill=BLUE[2], outline=OUT)
    d.line([12, 21, 12, 25], fill=BLUE[2])
    d.line([12, 23, 19, 23], fill=CREAM[2])
    # blooms
    for cx, cy, c in ((9, 10, RED[2]), (16, 5, GOLD[2]), (23, 11, (226, 130, 170)),
                      (13, 13, (244, 240, 232)), (20, 15, (160, 120, 200))):
        d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=shade(c, 0.5))
        for dx, dy in ((0, -2), (-2, 0), (2, 0), (0, 2)):
            d.ellipse([cx + dx - 1, cy + dy - 1, cx + dx + 1, cy + dy + 1], fill=c)
        for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
            d.point([cx + dx, cy + dy], fill=shade(c, 0.8))
        d.point([cx, cy], fill=GOLD[0] if c == GOLD[2] else (250, 200, 60))
    save(im, "decor_flowers.png")


def _aquarium_frame(f):
    im, d = new(64, 40)
    shadow(d, 4, 39, 60)
    # cabinet
    box(d, 3, 27, 60, 37, WOOD[2])
    d.rectangle([2, 26, 61, 28], fill=WOOD[3], outline=OUT)
    for x0 in (6, 33):
        d.rectangle([x0, 30, x0 + 24, 35], fill=WOOD[1], outline=OUT)
        d.line([x0 + 1, 31, x0 + 23, 31], fill=WOOD[2])
    for x in (28, 35):
        d.rectangle([x, 32, x, 33], fill=GOLD[2])
    box(d, 4, 37, 9, 39, WOOD[0])
    box(d, 54, 37, 59, 39, WOOD[0])
    # tank: lid, water, gravel
    d.rectangle([4, 4, 59, 25], fill=(70, 146, 196), outline=OUT)
    d.rectangle([5, 7, 58, 9], fill=(134, 200, 228))
    d.line([5, 7, 58, 7], fill=SKY[2])
    d.rectangle([5, 15, 58, 22], fill=(56, 122, 176))
    box(d, 3, 1, 60, 5, IRON[1])
    rng = random.Random(55)
    d.rectangle([5, 22, 58, 24], fill=HAY[1])
    for _ in range(40):
        d.point([rng.randrange(5, 59), rng.randrange(22, 25)],
                fill=rng.choice((HAY[0], HAY[2], (150, 140, 130))))
    # weeds (tips sway in frame 2)
    for x, h, c in ((9, 12, GREEN[2]), (12, 8, GREEN[1]), (52, 11, GREEN[1]), (55, 7, GREEN[2])):
        for i in range(h):
            sway = (0, 1, 1, 0)[(i // 2 + x) % 4]
            if f and i > h // 2:
                sway = 1 - sway
            d.line([x + sway, 22 - i, x + sway + 1, 22 - i], fill=c)
    d.ellipse([42, 19, 49, 24], fill=IRON[2], outline=OUT)  # rock
    d.point([44, 20], fill=IRON[3])

    def swimmer(x, y, c, face):
        # slim fish, small tail; face = 1 right, -1 left; (x, y) is body centre
        tx = x - 4 * face
        d.polygon([(tx, y), (tx - 3 * face, y - 2), (tx - 3 * face, y + 2)], fill=shade(c, 0.82))
        d.ellipse([x - 4, y - 2, x + 4, y + 2], fill=c)
        d.line([x - 2, y - 2, x + 2, y - 2], fill=shade(c, 1.3))
        d.line([x - 2, y + 2, x + 2, y + 2], fill=shade(c, 0.66))
        d.point([x + 2 * face, y - 1], fill=OUT)

    swimmer(20 + 2 * f, 13, (244, 140, 40), 1)
    swimmer(41 - 2 * f, 11 + f, (250, 214, 70), -1)
    swimmer(30 + f, 19 - f, (230, 82, 80), 1)
    # bubbles rise in frame 2
    for x, y in ((49, 18), (47, 12), (15, 17), (16, 10)):
        y -= 2 * f
        d.point([x + f, y], fill=SKY[2])
        d.point([x + f + 1, y], fill=SKY[1])
        d.point([x + f, y + 1], fill=SKY[1])
    # glass glints
    d.line([7, 17, 7, 11], fill=SKY[1])
    d.line([8, 10, 10, 8], fill=SKY[2])
    d.line([57, 13, 57, 17], fill=SKY[0])
    return im


def aquarium():
    im, _ = new(128, 40)
    for f in range(2):
        im.paste(_aquarium_frame(f), (f * 64, 0))
    save(im, "decor_aquarium.png")


def _catbed_frame(f):
    im, d = new(32, 32)
    shadow(d, 4, 31, 27)
    # cushion: rim wall, rim top, hollow
    d.ellipse([1, 15, 30, 30], fill=TEAL[0], outline=OUT)
    d.ellipse([1, 12, 30, 27], fill=TEAL[1], outline=OUT)
    d.arc([2, 13, 29, 26], 180, 290, fill=TEAL[2])
    d.ellipse([4, 14, 27, 25], fill=CREAM[0], outline=TEAL[0])
    # curled body (top rises 1px on the breath-in)
    d.ellipse([7, 10 - f, 27, 24], fill=GINGER[1], outline=OUT)
    d.arc([9, 11 - f, 24, 21], 200, 300, fill=GINGER[2])
    for x in (16, 19, 22):  # back stripes
        d.line([x, 11 - f, x + 1, 14 - f], fill=GINGER[0])
    # head resting front-left
    d.polygon([(6, 17), (6, 11), (10, 15)], fill=GINGER[1], outline=OUT)
    d.polygon([(12, 15), (16, 11), (16, 17)], fill=GINGER[1], outline=OUT)
    d.ellipse([5, 13, 17, 23], fill=GINGER[1], outline=OUT)
    d.point([7, 14], fill=(236, 150, 140))
    d.point([15, 14], fill=(236, 150, 140))
    d.line([11, 14, 11, 16], fill=GINGER[0])
    d.line([7, 18, 9, 18], fill=OUT)  # closed eyes
    d.line([13, 18, 15, 18], fill=OUT)
    d.rectangle([9, 20, 13, 21], fill=CREAM[2])
    d.point([11, 19], fill=(200, 90, 90))
    # tail wrapped across the front
    d.line([(26, 20), (23, 23), (17, 24), (12, 24)], fill=OUT, width=4)
    d.line([(25, 20), (22, 23), (17, 23), (12, 23)], fill=GINGER[2], width=2)
    d.line([12, 23, 13, 23], fill=CREAM[2])
    # front lip of the cushion
    d.arc([1, 12, 30, 27], 40, 140, fill=OUT)
    d.arc([2, 13, 29, 26], 40, 140, fill=TEAL[2])
    return im


def catbed():
    im, _ = new(64, 32)
    for f in range(2):
        im.paste(_catbed_frame(f), (f * 32, 0))
    save(im, "decor_catbed.png")


NAMES = ["rug_round", "rug_runner", "painting", "clock", "fish", "flowers", "aquarium", "catbed"]


def main():
    os.makedirs(SPR, exist_ok=True)
    for fn in (rug_round, rug_runner, painting, clock, fish, flowers, aquarium, catbed):
        fn()


if __name__ == "__main__":
    main()
