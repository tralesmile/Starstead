#!/usr/bin/env python3
"""Original pixel art for a ridden horse: 48x48 frames, rows DOWN/LEFT/UP/RIGHT, columns stand/gallop A/gallop B.
Two layers so the rider sits between them: horse_ride_back.png (behind the rider) and horse_ride_front.png."""
from PIL import Image, ImageDraw

W = H = 48
OUT = (46, 28, 18, 255)
COAT = (156, 98, 54, 255)
LIT = (188, 128, 74, 255)
SHADE = (118, 72, 42, 255)
MANE = (62, 38, 26, 255)
HOOF = (50, 36, 28, 255)
MUZZLE = (208, 164, 120, 255)
BLANKET = (178, 58, 46, 255)
TRIM = (232, 190, 84, 255)
LEATHER = (96, 58, 32, 255)
PANTS = (74, 70, 88, 255)
BOOT = (112, 74, 42, 255)

def outline(im):
    src = im.copy()
    for y in range(H):
        for x in range(W):
            if src.getpixel((x, y))[3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if 0 <= x + dx < W and 0 <= y + dy < H and src.getpixel((x + dx, y + dy))[3] == 255:
                        im.putpixel((x, y), OUT)
                        break
    return im

def light(im):
    """Top-left light on the coat: lit where open above or left, shaded where open below or right."""
    src = im.copy()
    def same(x, y):
        return 0 <= x < W and 0 <= y < H and src.getpixel((x, y)) == COAT
    for y in range(H):
        for x in range(W):
            if src.getpixel((x, y)) != COAT:
                continue
            if not same(x, y - 2) or not same(x - 2, y):
                im.putpixel((x, y), LIT)
            if not same(x, y + 3) or not same(x + 2, y):
                im.putpixel((x, y), SHADE)
    return im

def blank():
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)

def leg(d, hip, knee, foot, col):
    d.line([hip, knee], fill=col, width=4)
    d.line([knee, foot], fill=col, width=3)
    d.rectangle([foot[0] - 1, foot[1] - 1, foot[0] + 2, foot[1] + 1], fill=HOOF)

def side(frame):
    """Facing left."""
    bob = [0, -1, 0][frame]
    back, d = blank()
    # legs: far pair darker. stand / stretched / gathered
    pose = [
        [((17, 32), (17, 39), (17, 44)), ((20, 32), (21, 39), (21, 44)), ((33, 32), (34, 39), (33, 44)), ((36, 31), (38, 38), (37, 44))],
        [((17, 31), (12, 36), (8, 41)), ((20, 31), (16, 38), (13, 43)), ((33, 31), (38, 36), (42, 41)), ((36, 30), (41, 35), (45, 39))],
        [((17, 31), (14, 37), (19, 41)), ((20, 31), (18, 38), (23, 43)), ((33, 31), (32, 38), (27, 42)), ((36, 30), (36, 37), (31, 40))],
    ][frame]
    for i in (1, 2):
        leg(d, pose[i][0], pose[i][1], pose[i][2], SHADE)
    tail = [[(38, 26), (43, 29), (43, 37)], [(38, 25), (45, 25), (47, 30)], [(38, 26), (44, 28), (45, 35)]][frame]
    d.line([(x, y + bob) for x, y in tail], fill=MANE, width=4)
    for i in (0, 3):
        leg(d, pose[i][0], pose[i][1], pose[i][2], COAT)
    d.ellipse([13, 23 + bob, 40, 36 + bob], fill=COAT)
    d.polygon([(14, 30 + bob), (7, 18 + bob), (12, 13 + bob), (22, 25 + bob)], fill=COAT)   # neck
    d.polygon([(12, 12 + bob), (6, 14 + bob), (1, 20 + bob), (3, 23 + bob), (8, 22 + bob), (13, 18 + bob)], fill=COAT)  # head
    light(back)
    d = ImageDraw.Draw(back)
    d.polygon([(10, 12 + bob), (10, 8 + bob), (13, 12 + bob)], fill=SHADE)                  # ear
    d.line([(13, 13 + bob), (18, 19 + bob), (22, 25 + bob)], fill=MANE, width=3)            # mane
    d.polygon([(1, 20 + bob), (4, 18 + bob), (6, 21 + bob), (3, 23 + bob)], fill=MUZZLE)
    d.point([(8, 15 + bob), (8, 16 + bob)], fill=OUT)
    d.line([(4, 19 + bob), (16, 24 + bob)], fill=LEATHER, width=1)                          # rein
    d.rectangle([20, 23 + bob, 33, 30 + bob], fill=BLANKET)
    d.line([(20, 30 + bob), (33, 30 + bob)], fill=TRIM)
    d.ellipse([20, 21 + bob, 31, 26 + bob], fill=LEATHER)
    outline(back)
    front, f = blank()
    f.line([(27, 25 + bob), (22, 29 + bob)], fill=PANTS, width=5)
    f.line([(22, 29 + bob), (23, 34 + bob)], fill=PANTS, width=4)
    f.rectangle([19, 34 + bob, 25, 36 + bob], fill=BOOT)
    outline(front)
    return back, front

def down(frame):
    """Coming toward the viewer: hindquarters behind the rider, neck and head in front."""
    bob = [0, -1, 0][frame]
    lift = [(0, 0), (4, 0), (0, 4)][frame]
    back, d = blank()
    leg(d, (17, 31), (16, 38), (16, 43 - lift[1] // 2), SHADE)
    leg(d, (31, 31), (32, 38), (32, 43 - lift[0] // 2), SHADE)
    d.ellipse([13, 21 + bob, 35, 37 + bob], fill=COAT)
    leg(d, (19, 33), (19, 39 - lift[0]), (19, 44 - lift[0]), COAT)
    leg(d, (28, 33), (28, 39 - lift[1]), (28, 44 - lift[1]), COAT)
    d.ellipse([15, 27 + bob, 33, 39 + bob], fill=COAT)   # chest
    light(back)
    d = ImageDraw.Draw(back)
    d.rectangle([13, 25 + bob, 35, 28 + bob], fill=BLANKET)
    outline(back)
    front, f = blank()
    f.polygon([(20, 37 + bob), (21, 27 + bob), (27, 27 + bob), (28, 37 + bob)], fill=COAT)      # neck
    f.polygon([(19, 25 + bob), (29, 25 + bob), (30, 30 + bob), (27, 38 + bob), (21, 38 + bob), (18, 30 + bob)], fill=COAT)  # head
    light(front)
    f = ImageDraw.Draw(front)
    f.polygon([(19, 26 + bob), (17, 21 + bob), (22, 25 + bob)], fill=SHADE)
    f.polygon([(29, 26 + bob), (31, 21 + bob), (26, 25 + bob)], fill=SHADE)
    f.polygon([(22, 24 + bob), (26, 24 + bob), (24, 31 + bob)], fill=MANE)                       # forelock
    f.rectangle([21, 35 + bob, 27, 38 + bob], fill=MUZZLE)
    f.point([(22, 36 + bob), (26, 36 + bob)], fill=OUT)
    f.point([(20, 30 + bob), (28, 30 + bob), (20, 31 + bob), (28, 31 + bob)], fill=OUT)          # eyes
    f.line([(19, 34 + bob), (29, 34 + bob)], fill=LEATHER)
    for x0, x1 in ((15, 12), (33, 36)):                                                          # rider's legs
        f.line([(x0, 27 + bob), (x1, 31 + bob)], fill=PANTS, width=3)
        f.rectangle([x1 - 1, 32 + bob, x1 + 1, 35 + bob], fill=BOOT)
    outline(front)
    return back, front

def up(frame):
    """Going away: head beyond the rider, rump and tail in front."""
    bob = [0, -1, 0][frame]
    lift = [(0, 0), (4, 0), (0, 4)][frame]
    back, d = blank()
    d.polygon([(21, 28 + bob), (22, 12 + bob), (26, 12 + bob), (27, 28 + bob)], fill=COAT)
    d.ellipse([19, 6 + bob, 29, 17 + bob], fill=COAT)
    leg(d, (18, 28), (17, 36), (17, 41 - lift[0] // 2), SHADE)
    leg(d, (30, 28), (31, 36), (31, 41 - lift[1] // 2), SHADE)
    d.ellipse([14, 20 + bob, 34, 33 + bob], fill=COAT)
    light(back)
    d = ImageDraw.Draw(back)
    d.polygon([(20, 9 + bob), (19, 3 + bob), (23, 7 + bob)], fill=SHADE)
    d.polygon([(28, 9 + bob), (29, 3 + bob), (25, 7 + bob)], fill=SHADE)
    d.line([(24, 7 + bob), (24, 24 + bob)], fill=MANE, width=3)
    outline(back)
    front, f = blank()
    leg(f, (19, 34), (19, 40 - lift[1]), (19, 44 - lift[1]), COAT)
    leg(f, (29, 34), (29, 40 - lift[0]), (29, 44 - lift[0]), COAT)
    f.ellipse([14, 27 + bob, 34, 40 + bob], fill=COAT)
    light(front)
    f = ImageDraw.Draw(front)
    f.rectangle([16, 26 + bob, 32, 29 + bob], fill=BLANKET)
    f.line([(16, 29 + bob), (32, 29 + bob)], fill=TRIM)
    sway = [0, -2, 2][frame]
    f.line([(24, 30 + bob), (24 + sway // 2, 36 + bob), (24 + sway, 43 + bob)], fill=MANE, width=4)
    for x0, x1 in ((15, 12), (33, 36)):
        f.line([(x0, 26 + bob), (x1, 31 + bob)], fill=PANTS, width=3)
        f.rectangle([x1 - 1, 32 + bob, x1 + 1, 35 + bob], fill=BOOT)
    outline(front)
    return back, front

def sheets():
    out = [Image.new("RGBA", (W * 3, H * 4), (0, 0, 0, 0)) for _ in range(2)]
    for col in range(3):
        left = side(col)
        rows = [down(col), left, up(col), tuple(i.transpose(Image.FLIP_LEFT_RIGHT) for i in left)]
        for row, pair in enumerate(rows):
            for k in range(2):
                out[k].paste(pair[k], (col * W, row * H))
    return out

COATS = {COAT: 0, LIT: 1, SHADE: 2}
STEEL = [(150, 158, 170, 255), (204, 212, 222, 255), (102, 108, 124, 255)]
CLOTH = [(70, 98, 160, 255), (104, 134, 194, 255), (48, 68, 118, 255)]
SADDLE_TAN = [(196, 146, 78, 255), (236, 196, 112, 255)]

def gear_masks(slot, row):
    """(layer index, box) pairs a worn piece covers; layer 0 = behind the rider, 1 = in front."""
    if slot == "armour":
        return {0: [(1, (24, 31, 38, 39))], 1: [(0, (0, 10, 15, 25))], 2: [(0, (18, 2, 30, 17))], 3: [(0, (33, 10, 48, 25))]}[row]
    if slot == "coat":
        return {0: [(0, (13, 28, 36, 35))], 1: [(0, (29, 22, 41, 34))], 2: [(1, (14, 29, 35, 37))], 3: [(0, (7, 22, 19, 34))]}[row]
    return []

def gear_sheet(slot, k, base):
    out = Image.new("RGBA", base[k].size, (0, 0, 0, 0))
    for row in range(4):
        for col in range(3):
            if slot == "saddle":   # a tooled tan saddle blanket in place of the plain red one
                for y in range(H):
                    for x in range(W):
                        c = base[k].getpixel((col * W + x, row * H + y))
                        if c in (BLANKET, TRIM):
                            out.putpixel((col * W + x, row * H + y), SADDLE_TAN[0 if c == BLANKET else 1])
                continue
            for layer, (x0, y0, x1, y1) in gear_masks(slot, row):
                if layer != k:
                    continue
                for y in range(y0, y1):
                    for x in range(x0, x1):
                        c = base[k].getpixel((col * W + x, row * H + y))
                        if c in COATS:
                            pal = STEEL if slot == "armour" else CLOTH
                            rivet = slot == "armour" and (x + y) % 5 == 0
                            out.putpixel((col * W + x, row * H + y), pal[1] if rivet else pal[COATS[c]])
    return out

if __name__ == "__main__":
    b, fr = sheets()
    b.save("assets/sprites/horse_ride_back.png")
    fr.save("assets/sprites/horse_ride_front.png")
    for slot in ("saddle", "coat", "armour"):
        for k, name in ((0, "back"), (1, "front")):
            gear_sheet(slot, k, (b, fr)).save("assets/sprites/horse_ride_%s_%s.png" % (slot, name))
