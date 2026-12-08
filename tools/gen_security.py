#!/usr/bin/env python3
"""Home-security sprites (original, CC0): kennel, strongbox, door bolt icon, door padlock, farm dog.
Light from top-left, 1px dark outlines, warm wood matching gen_build.py. Deterministic."""
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPR = os.path.join(ROOT, "assets", "sprites")
OUT = (42, 26, 16, 255)
WOOD = [(110, 70, 38), (138, 90, 52), (166, 112, 63), (190, 132, 76)]
LIT = (214, 156, 96)
ROOF = [(88, 40, 32), (128, 56, 40), (164, 78, 50), (196, 106, 66)]
IRON = [(48, 46, 52), (72, 70, 78), (102, 100, 110), (142, 140, 150), (190, 190, 198)]
BRASS = [(150, 100, 30), (204, 150, 44), (236, 192, 64), (255, 232, 140)]


def new(w, h):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def save(im, name):
    im.save(os.path.join(SPR, name))
    print("wrote", name)


def outline(im, col=OUT):
    """1px outline (4-neighbour) painted on transparent pixels around the shape."""
    px = im.load()
    w, h = im.size
    edge = [(x, y) for y in range(h) for x in range(w)
            if px[x, y][3] == 0 and any(
                0 <= x + dx < w and 0 <= y + dy < h and px[x + dx, y + dy][3] == 255
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
    for p in edge:
        px[p] = col
    return im


def kennel():
    rng = random.Random(71)
    im, d = new(32, 40)
    # front wall with gable
    d.polygon([(4, 20), (15, 8), (16, 8), (27, 20), (27, 38), (4, 38)], fill=WOOD[1])
    # horizontal plank courses
    for y in range(18, 38, 5):
        d.line([4, y, 27, y], fill=WOOD[2])
        d.line([4, y + 4, 27, y + 4], fill=WOOD[0])
        for _ in range(2):
            gx = rng.randrange(5, 24)
            d.line([gx, y + 2, gx + 2, y + 2], fill=WOOD[2])
    d.line([4, 20, 4, 37], fill=WOOD[3])
    d.line([27, 20, 27, 37], fill=WOOD[0])
    d.line([4, 38, 27, 38], fill=WOOD[0])
    # arched doorway
    d.ellipse([9, 22, 22, 33], fill=OUT)
    d.rectangle([9, 28, 22, 38], fill=OUT)
    d.ellipse([11, 24, 20, 33], fill=(24, 14, 12))
    d.rectangle([11, 29, 20, 38], fill=(24, 14, 12))
    d.line([12, 37, 19, 37], fill=(150, 110, 52))   # straw bed
    d.line([11, 38, 20, 38], fill=(188, 146, 66))
    d.point([(13, 36), (17, 36)], fill=(214, 176, 84))
    # name plank with a little bone
    d.rectangle([9, 15, 22, 20], fill=LIT, outline=OUT)
    d.line([12, 17, 19, 18], fill=LIT)
    d.rectangle([13, 17, 18, 18], fill=(250, 238, 208))
    d.point([(12, 16), (12, 19), (19, 16), (19, 19), (12, 17), (19, 18), (12, 18), (19, 17)], fill=(250, 238, 208))
    # pitched plank roof: two slopes with overhang; left lit, right shaded
    left = [(15, 2), (15, 8), (3, 21), (1, 21), (1, 17)]
    right = [(16, 2), (30, 17), (30, 21), (28, 21), (16, 8)]
    roof, rd = new(32, 40)
    rd.polygon(left, fill=ROOF[2])
    rd.polygon(right, fill=ROOF[1])
    for x in range(1, 31):
        col = [y for y in range(40) if roof.getpixel((x, y))[3]]
        if not col:
            continue
        lit = x <= 15
        rd.point((x, col[0]), fill=ROOF[3] if lit else ROOF[2])
        rd.point((x, col[-1]), fill=ROOF[1] if lit else ROOF[0])
        if x % 4 == 0:   # plank seams
            for y in col[1:]:
                rd.point((x, y), fill=ROOF[1] if lit else ROOF[0])
    outline(roof)
    im.alpha_composite(roof)
    # ridge cap
    d.rectangle([14, 1, 17, 4], fill=WOOD[3], outline=OUT)
    outline(im)
    # ground line
    d.line([4, 39, 27, 39], fill=OUT)
    save(im, "build_kennel.png")


def strongbox():
    im, d = new(32, 32)
    # top face
    d.polygon([(6, 8), (25, 8), (28, 13), (3, 13)], fill=IRON[2])
    d.line([6, 8, 25, 8], fill=IRON[3])
    # front face
    d.rectangle([3, 13, 28, 28], fill=IRON[1])
    d.line([3, 13, 28, 13], fill=IRON[4])
    d.line([3, 14, 3, 28], fill=IRON[2])
    d.line([28, 14, 28, 28], fill=IRON[0])
    d.line([3, 28, 28, 28], fill=IRON[0])
    # iron bands over top and front, with rivets
    for x in (6, 22):
        d.polygon([(x + 2, 8), (x + 4, 8), (x + 3, 13), (x, 13)], fill=IRON[0])
        d.rectangle([x, 14, x + 3, 28], fill=IRON[0])
        d.line([x, 14, x, 28], fill=IRON[2])
        for y in (16, 21, 26):
            d.point((x + 2, y), fill=IRON[4])
    # brass lock plate with keyhole
    d.rectangle([11, 15, 20, 26], fill=BRASS[1], outline=OUT)
    d.line([12, 16, 19, 16], fill=BRASS[3])
    d.line([12, 16, 12, 25], fill=BRASS[2])
    d.line([13, 25, 19, 25], fill=BRASS[0])
    d.ellipse([14, 18, 17, 21], fill=OUT)
    d.rectangle([15, 21, 16, 23], fill=OUT)
    d.point((13, 17), fill=BRASS[3])
    # squat feet
    for x in (4, 23):
        d.rectangle([x, 29, x + 4, 30], fill=IRON[0])
    outline(im)
    save(im, "build_strongbox.png")


def door_bolt():
    im, d = new(32, 32)
    # back plate
    d.rectangle([2, 6, 29, 15], fill=WOOD[2])
    d.line([2, 6, 29, 6], fill=LIT)
    d.line([2, 15, 29, 15], fill=WOOD[0])
    outline(im)
    # the bolt rod
    d.rectangle([3, 8, 28, 13], fill=IRON[3], outline=OUT)
    d.line([4, 9, 27, 9], fill=IRON[4])
    d.line([4, 12, 27, 12], fill=IRON[2])
    # two keeper staples
    for x in (5, 22):
        d.rectangle([x, 5, x + 4, 16], fill=IRON[1], outline=OUT)
        d.line([x + 1, 6, x + 1, 15], fill=IRON[3])
        d.point([(x + 2, 7), (x + 2, 14)], fill=IRON[4])
    # sliding knob so it reads as a bolt
    d.rectangle([14, 5, 17, 9], fill=IRON[2], outline=OUT)
    d.ellipse([13, 2, 18, 6], fill=IRON[3], outline=OUT)
    d.point((15, 3), fill=IRON[4])
    # padlock hanging in front
    lock, ld = new(32, 32)
    ld.rectangle([11, 13, 20, 14], fill=IRON[4])
    ld.rectangle([11, 14, 12, 19], fill=IRON[4])
    ld.rectangle([19, 14, 20, 19], fill=IRON[2])
    outline(lock)
    ld.rectangle([8, 18, 23, 29], fill=BRASS[1], outline=OUT)
    ld.line([9, 19, 22, 19], fill=BRASS[3])
    ld.line([9, 20, 9, 28], fill=BRASS[2])
    ld.line([10, 28, 22, 28], fill=BRASS[0])
    ld.line([22, 21, 22, 28], fill=BRASS[0])
    ld.ellipse([14, 21, 17, 24], fill=OUT)
    ld.rectangle([15, 24, 16, 26], fill=OUT)
    im.alpha_composite(lock)
    save(im, "build_door_bolt.png")


def padlock():
    im, d = new(10, 12)
    # shackle
    d.rectangle([3, 1, 6, 1], fill=IRON[4])
    d.rectangle([2, 2, 2, 5], fill=IRON[4])
    d.rectangle([7, 2, 7, 5], fill=IRON[3])
    # body
    d.rectangle([1, 5, 8, 10], fill=BRASS[2])
    d.line([1, 5, 8, 5], fill=BRASS[3])
    d.line([2, 10, 8, 10], fill=BRASS[0])
    d.line([8, 6, 8, 10], fill=BRASS[1])
    d.rectangle([4, 7, 5, 8], fill=OUT)
    outline(im)
    save(im, "door_padlock.png")


# ---- farm dog ----
FUR = [(124, 76, 38), (170, 112, 56), (208, 152, 84), (232, 188, 120)]
CREAM = (248, 226, 180)
EAR = (112, 66, 36)
RED = (192, 48, 38)
NOSE = (30, 20, 16)


def head(d, x, y):
    """Head facing right; (x, y) is the top-left of the skull (about 11x9)."""
    d.ellipse([x, y, x + 8, y + 8], fill=FUR[2])
    d.line([x + 2, y + 1, x + 5, y + 1], fill=FUR[3])
    d.rectangle([x + 6, y + 4, x + 10, y + 7], fill=CREAM)     # muzzle
    d.rectangle([x + 9, y + 4, x + 10, y + 5], fill=NOSE)
    # floppy ear
    d.polygon([(x + 1, y + 1), (x + 3, y + 1), (x + 3, y + 6), (x + 1, y + 7), (x, y + 5), (x, y + 3)], fill=EAR)


def eye(d, x, y):
    d.rectangle([x, y, x, y + 1], fill=NOSE)


def collar(d, pts):
    d.line(pts, fill=RED, width=2)


def leg(d, hip, foot, col):
    d.line([hip, foot], fill=col, width=2)
    d.rectangle([foot[0], 19, foot[0] + 2, 20] if foot[1] >= 19 else [foot[0], foot[1], foot[0] + 2, foot[1] + 1],
                fill=CREAM if col != FUR[0] else FUR[2])


def part(im, fn):
    """Draw one body part with its own outline so overlapping parts stay readable."""
    layer, d = new(28, 22)
    fn(d)
    outline(layer)
    im.alpha_composite(layer)


def dog_sit():
    im, _ = new(28, 22)

    def tail(d):
        d.line([(8, 19), (4, 19), (2, 16)], fill=FUR[1], width=2)
        d.point((2, 15), fill=CREAM)

    def body(d):
        d.polygon([(16, 8), (19, 10), (19, 16), (14, 19), (9, 19), (9, 15), (12, 11)], fill=FUR[1])
        d.line([(15, 9), (11, 13)], fill=FUR[2], width=2)
        d.polygon([(18, 11), (19, 12), (19, 15), (17, 16), (16, 13)], fill=CREAM)   # chest

    def haunch(d):
        d.ellipse([7, 13, 15, 20], fill=FUR[1])
        d.line([9, 14, 12, 14], fill=FUR[2])
        d.rectangle([13, 19, 16, 20], fill=CREAM)   # hind paw

    def front(d):
        d.rectangle([17, 14, 18, 20], fill=FUR[2])
        d.rectangle([17, 19, 20, 20], fill=CREAM)

    def top(d):
        head(d, 14, 2)
        eye(d, 19, 5)
        collar(d, [(15, 11), (19, 11)])
        d.point((18, 12), fill=BRASS[2])

    for fn in (tail, body, haunch, front, top):
        part(im, fn)
    return im


def dog_run(gathered):
    im, _ = new(28, 22)
    lift = 1 if gathered else 0

    def far(d):
        if gathered:
            leg(d, (9, 14), (11, 18), FUR[0])
            leg(d, (16, 14), (14, 17), FUR[0])
        else:
            leg(d, (8, 13), (5, 17), FUR[0])
            leg(d, (17, 13), (19, 19), FUR[0])

    def tail(d):
        pts = [(6, 11), (3, 8), (3, 5)] if gathered else [(6, 11), (3, 10), (1, 7)]
        d.line(pts, fill=FUR[1], width=2)
        d.point(pts[-1], fill=CREAM)

    def body(d):
        d.ellipse([5, 8 - lift, 19, 16 - lift], fill=FUR[1])
        d.line([8, 9 - lift, 16, 9 - lift], fill=FUR[2])
        d.line([7, 10 - lift, 14, 10 - lift], fill=FUR[2])
        d.ellipse([14, 11 - lift, 18, 15 - lift], fill=CREAM)

    def near(d):
        if gathered:
            leg(d, (8, 13), (12, 19), FUR[1])
            leg(d, (17, 13), (15, 19), FUR[1])
        else:
            leg(d, (8, 13), (2, 19), FUR[1])
            leg(d, (17, 13), (22, 18), FUR[1])

    def top(d):
        head(d, 16, 3 - lift)
        eye(d, 21, 6 - lift)
        collar(d, [(16, 10 - lift), (19, 12 - lift)])
        d.point((19, 13 - lift), fill=BRASS[2])
        if not gathered:
            d.point((23, 11), fill=(232, 112, 120))   # tongue

    for fn in (far, tail, body, near, top):
        part(im, fn)
    return im


def dog_sleep():
    im, _ = new(28, 22)

    def body(d):
        d.ellipse([3, 11, 19, 22], fill=FUR[1])
        d.rectangle([0, 21, 27, 21], fill=(0, 0, 0, 0))
        d.line([7, 12, 14, 12], fill=FUR[2])
        d.line([6, 13, 11, 13], fill=FUR[2])

    def paws(d):
        d.rectangle([18, 19, 25, 20], fill=FUR[2])
        d.rectangle([23, 19, 25, 20], fill=CREAM)

    def top(d):
        head(d, 15, 11)
        d.line([20, 15, 21, 15], fill=NOSE)   # closed eye
        collar(d, [(15, 18), (17, 20)])

    def tail(d):
        d.line([(4, 18), (6, 20), (12, 20)], fill=FUR[2], width=2)
        d.rectangle([12, 19, 13, 20], fill=CREAM)

    for fn in (body, paws, top, tail):
        part(im, fn)
    return im


def farm_dog():
    sheet, _ = new(112, 22)
    for i, fr in enumerate((dog_sit(), dog_run(False), dog_run(True), dog_sleep())):
        sheet.alpha_composite(fr, (i * 28, 0))
    save(sheet, "farm_dog.png")


if __name__ == "__main__":
    os.makedirs(SPR, exist_ok=True)
    kennel(); strongbox(); door_bolt(); padlock(); farm_dog()
