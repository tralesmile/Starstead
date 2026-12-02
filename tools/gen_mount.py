#!/usr/bin/env python3
"""Original pixel art for the horse and the cow, ridden and not. Deterministic.
Ridden: 48x48 frames, rows DOWN/LEFT/UP/RIGHT, columns stand/gallop A/gallop B, in two layers so the rider
sits between them: <species>_ride_back.png (behind the rider) and <species>_ride_front.png, plus gear layers.
The blanket and saddle seat are only in the saddle gear layer: without that gear the mount is ridden bareback.
Seated rider: rider_seat.png (32x192, one 32x48 frame per row), made from player_hd.png (run gen_player_hd.py first).
Unridden: <species>.png, 96x48 = two 48x48 frames (stand, step), side view facing right: the same drawing
without tack. Run tools/gen_gear.py afterwards (the standing overlays are clipped to these sheets)."""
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

SADDLED = False              # True while drawing the version the saddle layer is cut from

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

def light(im, base=COAT, lit=LIT, shade=SHADE):
    """Top-left light on the coat: lit where open above or left, shaded where open below or right."""
    src = im.copy()
    def same(x, y):
        return 0 <= x < W and 0 <= y < H and src.getpixel((x, y)) == base
    for y in range(H):
        for x in range(W):
            if src.getpixel((x, y)) != base:
                continue
            if not same(x, y - 2) or not same(x - 2, y):
                im.putpixel((x, y), lit)
            if not same(x, y + 3) or not same(x + 2, y):
                im.putpixel((x, y), shade)
    return im

def blank():
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)

def leg(d, hip, knee, foot, col, thick=4):
    d.line([hip, knee], fill=col, width=thick)
    d.line([knee, foot], fill=col, width=3)
    d.rectangle([foot[0] - 1, foot[1] - 1, foot[0] + 2, foot[1] + 1], fill=HOOF)

def side(frame, tack=True, pose_=None):
    """Facing left. pose_ overrides the legs (used for the unridden walking step)."""
    bob = 0 if pose_ else [0, -1, 0][frame]
    back, d = blank()
    # legs: far pair darker. stand / stretched / gathered
    pose = [
        [((17, 32), (17, 39), (17, 44)), ((20, 32), (21, 39), (21, 44)), ((33, 32), (34, 39), (33, 44)), ((36, 31), (38, 38), (37, 44))],
        [((17, 31), (12, 36), (8, 41)), ((20, 31), (16, 38), (13, 43)), ((33, 31), (38, 36), (42, 41)), ((36, 30), (41, 35), (45, 39))],
        [((17, 31), (14, 37), (19, 41)), ((20, 31), (18, 38), (23, 43)), ((33, 31), (32, 38), (27, 42)), ((36, 30), (36, 37), (31, 40))],
    ][frame]
    if pose_:
        pose = pose_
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
    if not tack:                                                                            # bare back: show the build
        d.line([(21, 24 + bob), (25, 25 + bob)], fill=MANE, width=2)                         # mane runs onto the withers
        d.line([(33, 26 + bob), (31, 29 + bob), (32, 33 + bob)], fill=SHADE)                 # haunch
        d.line([(19, 28 + bob), (21, 31 + bob), (20, 33 + bob)], fill=SHADE)                 # shoulder
        d.line([(34, 24 + bob), (37, 26 + bob)], fill=LIT)
        outline(back)
        return back, None
    d.line([(4, 19 + bob), (16, 24 + bob)], fill=LEATHER, width=1)                          # rein
    if SADDLED:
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
    if SADDLED:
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
    if SADDLED:
        f.rectangle([16, 26 + bob, 32, 29 + bob], fill=BLANKET)
        f.line([(16, 29 + bob), (32, 29 + bob)], fill=TRIM)
    sway = [0, -2, 2][frame]
    f.line([(24, 30 + bob), (24 + sway // 2, 36 + bob), (24 + sway, 43 + bob)], fill=MANE, width=4)
    for x0, x1 in ((15, 12), (33, 36)):
        f.line([(x0, 26 + bob), (x1, 31 + bob)], fill=PANTS, width=3)
        f.rectangle([x1 - 1, 32 + bob, x1 + 1, 35 + bob], fill=BOOT)
    outline(front)
    return back, front

# unridden walking step: a near and a far leg reach, the other two trail
HORSE_STEP = [((17, 32), (15, 39), (14, 43)), ((20, 32), (23, 39), (24, 44)), ((33, 32), (36, 39), (37, 44)), ((36, 31), (35, 38), (33, 43))]

# ---------------------------------------------------------------- cow
WHITE = (228, 220, 204, 255)
WHITE_LIT = (250, 246, 236, 255)
WHITE_SHADE = (184, 170, 158, 255)
PATCH = (88, 66, 54, 255)
PATCH_LIT = (116, 90, 72, 255)
PATCH_SHADE = (66, 48, 40, 255)
PINK = (232, 164, 150, 255)
PINK_SHADE = (196, 122, 114, 255)
HORN = (232, 212, 160, 255)
HORN_SHADE = (184, 158, 110, 255)
PATCHED = {WHITE: PATCH, WHITE_LIT: PATCH_LIT, WHITE_SHADE: PATCH_SHADE}

def cow_light(im):
    return light(im, WHITE, WHITE_LIT, WHITE_SHADE)

def patches(im, shapes, bob=0):
    """Dark hide patches that keep the light of the coat under them. shapes = polygons."""
    mask = Image.new("1", (W, H), 0)
    m = ImageDraw.Draw(mask)
    for pts in shapes:
        m.polygon([(x, y + bob) for x, y in pts], fill=1)
    for y in range(H):
        for x in range(W):
            c = im.getpixel((x, y))
            if mask.getpixel((x, y)) and c in PATCHED:
                im.putpixel((x, y), PATCHED[c])

# stand / reaching / gathered. A cow lumbers, so its legs swing less than a horse's. far pair = 1, 2
COW_LEGS = [
    [((17, 33), (17, 39), (17, 44)), ((21, 33), (22, 39), (22, 44)), ((34, 33), (34, 39), (34, 44)), ((38, 32), (39, 39), (38, 44))],
    [((17, 33), (14, 38), (11, 42)), ((21, 33), (18, 39), (16, 44)), ((34, 33), (37, 38), (40, 42)), ((38, 32), (41, 37), (43, 41))],
    [((17, 33), (15, 38), (19, 42)), ((21, 33), (20, 39), (24, 43)), ((34, 33), (33, 39), (30, 43)), ((38, 32), (38, 38), (34, 42))],
]
COW_STEP = [((17, 33), (16, 39), (15, 43)), ((21, 33), (23, 39), (24, 44)), ((34, 33), (36, 39), (36, 44)), ((38, 32), (37, 39), (36, 43))]

def cow_side(frame, tack=True, pose_=None):
    """Facing left."""
    bob = 0 if pose_ else [0, -1, 0][frame]
    pose = pose_ or COW_LEGS[frame]
    back, d = blank()
    for i in (1, 2):
        leg(d, pose[i][0], pose[i][1], pose[i][2], WHITE_SHADE)
    tail = [[(40, 24), (43, 27), (43, 35)], [(40, 23), (44, 25), (45, 33)], [(40, 24), (43, 28), (44, 36)]][frame]
    d.line([(x, y + bob) for x, y in tail], fill=WHITE_SHADE, width=2)
    tx, ty = tail[-1]
    d.ellipse([tx - 1, ty - 1 + bob, tx + 2, ty + 4 + bob], fill=PATCH_SHADE)               # tail tuft
    d.ellipse([29, 33 + bob, 36, 39 + bob], fill=PINK)                                      # udder
    d.point([(30, 40 + bob), (33, 40 + bob)], fill=PINK_SHADE)
    for i in (0, 3):
        leg(d, pose[i][0], pose[i][1], pose[i][2], WHITE)
    d.ellipse([13, 21 + bob, 41, 36 + bob], fill=WHITE)                                     # barrel
    d.polygon([(22, 21 + bob), (36, 21 + bob), (41, 24 + bob), (41, 31 + bob), (36, 33 + bob), (22, 30 + bob)], fill=WHITE)  # square hips
    d.polygon([(18, 22 + bob), (9, 18 + bob), (8, 27 + bob), (17, 34 + bob)], fill=WHITE)   # thick neck and dewlap
    d.polygon([(6, 16 + bob), (12, 16 + bob), (14, 19 + bob), (12, 25 + bob), (7, 28 + bob), (3, 28 + bob), (2, 24 + bob)], fill=WHITE)  # head
    cow_light(back)
    patches(back, [[(23, 21), (31, 21), (32, 26), (28, 29), (24, 28), (21, 24)],
                   [(35, 27), (40, 25), (43, 31), (38, 35), (34, 32)],
                   [(15, 29), (19, 28), (21, 33), (18, 36), (14, 33)],
                   [(10, 14), (16, 17), (15, 23), (11, 22), (9, 18)]], bob)
    d = ImageDraw.Draw(back)
    d.line([(10, 16 + bob), (10, 13 + bob), (8, 11 + bob)], fill=HORN, width=2)             # horn
    d.point([(11, 14 + bob), (11, 15 + bob)], fill=HORN_SHADE)
    d.polygon([(12, 17 + bob), (18, 16 + bob), (16, 19 + bob), (12, 20 + bob)], fill=PATCH)  # ear
    d.point([(14, 18 + bob), (15, 18 + bob)], fill=PINK)
    d.polygon([(2, 24 + bob), (6, 23 + bob), (8, 27 + bob), (6, 28 + bob), (3, 28 + bob)], fill=PINK)  # muzzle
    d.point([(3, 25 + bob)], fill=OUT)
    d.line([(4, 27 + bob), (6, 27 + bob)], fill=PINK_SHADE)
    d.point([(8, 20 + bob), (8, 21 + bob)], fill=OUT)                                        # eye
    if not tack:
        d.line([(36, 23 + bob), (39, 25 + bob)], fill=WHITE_LIT)                             # hip bone
        d.line([(20, 28 + bob), (22, 31 + bob), (21, 33 + bob)], fill=WHITE_SHADE)
        outline(back)
        return back, None
    d.line([(5, 25 + bob), (18, 23 + bob)], fill=LEATHER, width=1)                           # rein
    if SADDLED:
        d.rectangle([21, 21 + bob, 34, 29 + bob], fill=BLANKET)
        d.line([(21, 29 + bob), (34, 29 + bob)], fill=TRIM)
        d.ellipse([21, 19 + bob, 32, 24 + bob], fill=LEATHER)
    outline(back)
    front, f = blank()
    f.line([(28, 23 + bob), (23, 28 + bob)], fill=PANTS, width=5)
    f.line([(23, 28 + bob), (24, 33 + bob)], fill=PANTS, width=4)
    f.rectangle([20, 33 + bob, 26, 35 + bob], fill=BOOT)
    outline(front)
    return back, front

def cow_down(frame):
    bob = [0, -1, 0][frame]
    lift = [(0, 0), (3, 0), (0, 3)][frame]
    back, d = blank()
    leg(d, (14, 31), (13, 38), (13, 43 - lift[1] // 2), WHITE_SHADE)
    leg(d, (34, 31), (35, 38), (35, 43 - lift[0] // 2), WHITE_SHADE)
    d.ellipse([10, 20 + bob, 38, 37 + bob], fill=WHITE)
    leg(d, (18, 33), (18, 39 - lift[0]), (18, 44 - lift[0]), WHITE)
    leg(d, (30, 33), (30, 39 - lift[1]), (30, 44 - lift[1]), WHITE)
    d.ellipse([14, 27 + bob, 34, 39 + bob], fill=WHITE)                                      # brisket
    cow_light(back)
    patches(back, [[(9, 22), (17, 20), (16, 30), (9, 32)], [(31, 30), (39, 26), (39, 36), (33, 37)]], bob)
    d = ImageDraw.Draw(back)
    if SADDLED:
        d.rectangle([11, 24 + bob, 37, 27 + bob], fill=BLANKET)
    outline(back)
    front, f = blank()
    f.polygon([(19, 36 + bob), (20, 27 + bob), (28, 27 + bob), (29, 36 + bob)], fill=WHITE)  # neck
    f.polygon([(18, 25 + bob), (30, 25 + bob), (31, 29 + bob), (28, 38 + bob), (20, 38 + bob), (17, 29 + bob)], fill=WHITE)  # broad head
    cow_light(front)
    patches(front, [[(16, 24), (22, 24), (22, 30), (20, 34), (16, 31)], [(28, 24), (32, 25), (31, 30), (28, 29)]], bob)
    f = ImageDraw.Draw(front)
    f.polygon([(18, 26 + bob), (12, 25 + bob), (14, 29 + bob), (18, 29 + bob)], fill=PATCH)    # ears out sideways
    f.polygon([(30, 26 + bob), (36, 25 + bob), (34, 29 + bob), (30, 29 + bob)], fill=PATCH)
    f.point([(15, 27 + bob), (16, 27 + bob), (32, 27 + bob), (33, 27 + bob)], fill=PINK)
    f.line([(20, 25 + bob), (18, 23 + bob), (18, 20 + bob)], fill=HORN, width=2)              # horns
    f.line([(28, 25 + bob), (30, 23 + bob), (30, 20 + bob)], fill=HORN, width=2)
    f.rectangle([19, 33 + bob, 29, 38 + bob], fill=PINK)                                       # wide muzzle
    f.line([(20, 38 + bob), (28, 38 + bob)], fill=PINK_SHADE)
    f.point([(21, 35 + bob), (22, 35 + bob), (26, 35 + bob), (27, 35 + bob)], fill=OUT)
    f.point([(20, 29 + bob), (28, 29 + bob), (20, 30 + bob), (28, 30 + bob)], fill=OUT)        # eyes
    for x0, x1 in ((12, 9), (36, 39)):                                                         # rider's legs
        f.line([(x0, 26 + bob), (x1, 30 + bob)], fill=PANTS, width=3)
        f.rectangle([x1 - 1, 31 + bob, x1 + 1, 34 + bob], fill=BOOT)
    outline(front)
    return back, front

def cow_up(frame):
    bob = [0, -1, 0][frame]
    lift = [(0, 0), (3, 0), (0, 3)][frame]
    back, d = blank()
    d.polygon([(19, 26 + bob), (20, 14 + bob), (28, 14 + bob), (29, 26 + bob)], fill=WHITE)
    d.ellipse([18, 9 + bob, 30, 19 + bob], fill=WHITE)
    leg(d, (15, 28), (14, 36), (14, 41 - lift[0] // 2), WHITE_SHADE)
    leg(d, (33, 28), (34, 36), (34, 41 - lift[1] // 2), WHITE_SHADE)
    d.ellipse([11, 19 + bob, 37, 33 + bob], fill=WHITE)
    cow_light(back)
    patches(back, [[(22, 8), (26, 8), (28, 20), (23, 21)], [(11, 22), (18, 20), (17, 28), (11, 29)]], bob)
    d = ImageDraw.Draw(back)
    d.line([(20, 11 + bob), (17, 9 + bob), (17, 6 + bob)], fill=HORN, width=2)
    d.line([(28, 11 + bob), (31, 9 + bob), (31, 6 + bob)], fill=HORN, width=2)
    d.polygon([(19, 13 + bob), (13, 12 + bob), (15, 16 + bob), (19, 16 + bob)], fill=PATCH)
    d.polygon([(29, 13 + bob), (35, 12 + bob), (33, 16 + bob), (29, 16 + bob)], fill=PATCH)
    outline(back)
    front, f = blank()
    f.ellipse([20, 36 + bob, 28, 42 + bob], fill=PINK)                                         # udder between the hind legs
    leg(f, (16, 34), (16, 40 - lift[1]), (16, 44 - lift[1]), WHITE)
    leg(f, (32, 34), (32, 40 - lift[0]), (32, 44 - lift[0]), WHITE)
    f.ellipse([11, 26 + bob, 37, 39 + bob], fill=WHITE)                                        # broad square rump
    f.rectangle([13, 27 + bob, 35, 34 + bob], fill=WHITE)
    cow_light(front)
    patches(front, [[(11, 32), (18, 30), (20, 36), (15, 40), (11, 37)], [(29, 28), (37, 29), (37, 35), (31, 36)]], bob)
    f = ImageDraw.Draw(front)
    if SADDLED:
        f.rectangle([13, 25 + bob, 35, 28 + bob], fill=BLANKET)
        f.line([(13, 28 + bob), (35, 28 + bob)], fill=TRIM)
    sway = [0, -2, 2][frame]
    f.line([(24, 29 + bob), (24 + sway // 2, 34 + bob), (24 + sway, 38 + bob)], fill=WHITE_SHADE, width=2)
    f.ellipse([22 + sway, 37 + bob, 26 + sway, 43 + bob], fill=PATCH_SHADE)
    for x0, x1 in ((12, 9), (36, 39)):
        f.line([(x0, 25 + bob), (x1, 30 + bob)], fill=PANTS, width=3)
        f.rectangle([x1 - 1, 31 + bob, x1 + 1, 34 + bob], fill=BOOT)
    outline(front)
    return back, front

VIEWS = {"horse": (down, side, up), "cow": (cow_down, cow_side, cow_up)}

def standing_sheet(species):
    """The unridden animal: stand and step, side view facing right."""
    side_fn, step = (side, HORSE_STEP) if species == "horse" else (cow_side, COW_STEP)
    out = Image.new("RGBA", (W * 2, H), (0, 0, 0, 0))
    for i in range(2):
        im = side_fn(0, False, step if i else None)[0]
        out.paste(im.transpose(Image.FLIP_LEFT_RIGHT), (i * W, 0))
    return out

def sheets(species="horse"):
    down_fn, side_fn, up_fn = VIEWS[species]
    out = [Image.new("RGBA", (W * 3, H * 4), (0, 0, 0, 0)) for _ in range(2)]
    for col in range(3):
        left = side_fn(col)
        rows = [down_fn(col), left, up_fn(col), tuple(i.transpose(Image.FLIP_LEFT_RIGHT) for i in left)]
        for row, pair in enumerate(rows):
            for k in range(2):
                out[k].paste(pair[k], (col * W, row * H))
    return out

COATS = {COAT: 0, LIT: 1, SHADE: 2, WHITE: 0, WHITE_LIT: 1, WHITE_SHADE: 2, PATCH: 0, PATCH_LIT: 1, PATCH_SHADE: 2}
STEEL = [(150, 158, 170, 255), (204, 212, 222, 255), (102, 108, 124, 255)]
CLOTH = [(70, 98, 160, 255), (104, 134, 194, 255), (48, 68, 118, 255)]
SADDLE_TAN = [(196, 146, 78, 255), (236, 196, 112, 255)]

def gear_masks(slot, row, species="horse"):
    """(layer index, box) pairs a worn piece covers; layer 0 = behind the rider, 1 = in front."""
    if species == "cow":
        if slot == "armour":
            return {0: [(1, (22, 28, 39, 33))], 1: [(0, (0, 14, 17, 29))], 2: [(0, (17, 8, 32, 20))], 3: [(0, (31, 14, 48, 29))]}[row]
        if slot == "coat":
            return {0: [(0, (10, 28, 39, 36))], 1: [(0, (29, 20, 43, 33))], 2: [(1, (10, 29, 39, 37))], 3: [(0, (5, 20, 19, 33))]}[row]
        return []
    if slot == "armour":
        return {0: [(1, (24, 31, 38, 39))], 1: [(0, (0, 10, 15, 25))], 2: [(0, (18, 2, 30, 17))], 3: [(0, (33, 10, 48, 25))]}[row]
    if slot == "coat":
        return {0: [(0, (13, 28, 36, 35))], 1: [(0, (29, 22, 41, 34))], 2: [(1, (14, 29, 35, 37))], 3: [(0, (7, 22, 19, 34))]}[row]
    return []

def saddle_sheet(bare, tacked):
    """What a saddled drawing adds over the bare one, with a tooled tan blanket."""
    out = Image.new("RGBA", bare.size, (0, 0, 0, 0))
    tan = {BLANKET: SADDLE_TAN[0], TRIM: SADDLE_TAN[1]}
    for y in range(bare.size[1]):
        for x in range(bare.size[0]):
            c = tacked.getpixel((x, y))
            if c != bare.getpixel((x, y)) and c[3]:
                out.putpixel((x, y), tan.get(c, c))
    return out

# ---------------------------------------------------------------- the seated rider
RIM = (24, 14, 10, 255)                                       # one near-black edge all round, so grass cannot eat it
TUNIC_EDGE = (34, 48, 26)
TUNIC = [(64, 89, 42), (86, 122, 46), (110, 148, 64), (136, 172, 82)]       # gen_player_hd PAL["tunic"][1:]
VEST = [(78, 32, 24), (104, 42, 28), (132, 56, 34), (160, 76, 44)]          # oxblood leather over the green shirt
SLEEVE = [(120, 84, 52), (150, 108, 66), (182, 138, 86), (208, 166, 108)]          # tan linen sleeves: warm, so grass cannot eat the arms
SLEEVE_X = {0: [(0, 9), (22, 31)], 1: [(14, 17)], 2: [(0, 9), (22, 31)], 3: [(14, 17)]}  # these columns are sleeves

def rider_sheet(player):
    """Idle frame of each facing: vest on the body, green sleeves, dark rim."""
    out = Image.new("RGBA", (32, 48 * 4), (0, 0, 0, 0))
    for row in range(4):
        src = player.crop((0, row * 48, 32, row * 48 + 48))
        im = src.copy()
        for y in range(48):
            for x in range(32):
                c = src.getpixel((x, y))
                if c[3] == 0:
                    continue
                edge = any(not (0 <= x + dx < 32 and 0 <= y + dy < 48) or src.getpixel((x + dx, y + dy))[3] == 0
                           for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                if edge or c[:3] == TUNIC_EDGE:
                    im.putpixel((x, y), RIM)
                elif c[:3] in TUNIC:
                    sleeve = any(a <= x <= b for a, b in SLEEVE_X[row])
                    im.putpixel((x, y), (SLEEVE if sleeve else VEST)[TUNIC.index(c[:3])] + (255,))
        out.paste(im, (0, row * 48))
    return out

def gear_sheet(slot, k, base, species="horse"):
    out = Image.new("RGBA", base[k].size, (0, 0, 0, 0))
    for row in range(4):
        for col in range(3):
            for layer, (x0, y0, x1, y1) in gear_masks(slot, row, species):
                if layer != k:
                    continue
                for y in range(y0, y1):
                    for x in range(x0, x1):
                        c = base[k].getpixel((col * W + x, row * H + y))
                        if c in COATS:
                            pal = STEEL if slot == "armour" else CLOTH
                            rivet = slot == "armour" and ((x % 4 == 1 and y % 4 == 1) if species == "cow" else (x + y) % 5 == 0)
                            out.putpixel((col * W + x, row * H + y), pal[1] if rivet else pal[COATS[c]])
    return out

if __name__ == "__main__":
    rider_sheet(Image.open("assets/sprites/player_hd.png").convert("RGBA")).save("assets/sprites/rider_seat.png")
    for species in VIEWS:
        SADDLED = True
        tacked = sheets(species)
        SADDLED = False
        b, fr = sheets(species)
        b.save("assets/sprites/%s_ride_back.png" % species)
        fr.save("assets/sprites/%s_ride_front.png" % species)
        for k, name in ((0, "back"), (1, "front")):
            saddle_sheet((b, fr)[k], tacked[k]).save("assets/sprites/%s_ride_saddle_%s.png" % (species, name))
        for slot in ("coat", "armour"):
            for k, name in ((0, "back"), (1, "front")):
                gear_sheet(slot, k, (b, fr), species).save("assets/sprites/%s_ride_%s_%s.png" % (species, slot, name))
        standing_sheet(species).save("assets/sprites/%s.png" % species)
