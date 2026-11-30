#!/usr/bin/env python3
"""Held tool sprites (original, CC0): 11 icons 16x16 in a 176x16 strip, handle at the bottom-left, head toward the upper right.
Order: hoe, watering_can, axe, pickaxe, rod, club, hand(empty), scythe, bow, sword, spear. Deterministic."""
import os
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = (42, 26, 16); WOOD = (150, 100, 58); WOOD_L = (186, 132, 78); STEEL = (176, 186, 196); STEEL_D = (110, 120, 134)
im = Image.new("RGBA", (176, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
def handle(ox):
    d.line([ox+2, 14, ox+11, 3], fill=OUT, width=3)
    d.line([ox+2, 14, ox+11, 3], fill=WOOD, width=1)
    d.point((ox+5, 11), fill=WOOD_L)
# hoe
handle(0); d.polygon([(10, 2), (15, 3), (14, 7), (11, 5)], fill=STEEL, outline=OUT)
# watering can
ox = 16; d.rectangle([ox+3, 6, ox+10, 13], fill=(70, 120, 190), outline=OUT); d.line([ox+10, 8, ox+14, 5], fill=OUT, width=2); d.line([ox+10, 8, ox+14, 5], fill=(70, 120, 190)); d.arc([ox+0, 4, ox+5, 10], 90, 270, fill=OUT); d.line([ox+4, 7, ox+9, 7], fill=(120, 170, 230))
# axe
ox = 32; handle(ox); d.polygon([(ox+8, 1), (ox+15, 2), (ox+14, 8), (ox+9, 6)], fill=STEEL, outline=OUT); d.line([ox+10, 3, ox+13, 4], fill=(230, 236, 242))
# pickaxe
ox = 48; handle(ox); d.arc([ox+5, -2, ox+16, 9], 200, 340, fill=OUT, width=3); d.arc([ox+5, -2, ox+16, 9], 205, 335, fill=STEEL, width=1)
# rod
ox = 64; d.line([ox+1, 15, ox+14, 2], fill=OUT, width=3); d.line([ox+1, 15, ox+14, 2], fill=WOOD_L, width=1); d.line([ox+14, 2, ox+15, 8], fill=(230, 230, 230)); d.point((ox+15, 9), fill=(220, 60, 60))
# club
ox = 80; d.line([ox+2, 14, ox+11, 4], fill=OUT, width=5); d.line([ox+2, 14, ox+11, 4], fill=WOOD, width=3); d.ellipse([ox+8, 1, ox+14, 7], fill=WOOD, outline=OUT); d.point((ox+10, 3), fill=WOOD_L)
# scythe (frame 7): long handle, curved blade sweeping to the upper right
ox = 112; handle(ox); d.arc([ox+3, -4, ox+16, 9], 200, 330, fill=OUT, width=3); d.arc([ox+3, -4, ox+16, 9], 205, 325, fill=STEEL, width=1); d.point((ox+8, 1), fill=(230, 236, 242))
# bow (frame 8): grip at the bottom-left, limbs curving up and right to the tips, straight string between them
ox = 128
limb = [(3, 2), (2, 3), (2, 4), (2, 5), (2, 6), (2, 7), (2, 8), (3, 9), (3, 10), (4, 11), (5, 12), (6, 12), (7, 13), (8, 13), (9, 13), (10, 13), (11, 13), (12, 13), (13, 12)]
for x, y in limb + [(4, 1), (14, 11)]:
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        d.point((ox+x+dx, y+dy), fill=OUT)
for x, y in limb + [(4, 1), (14, 11)]:
    d.point((ox+x, y), fill=WOOD)
for x, y in ((2, 4), (2, 5), (2, 6), (9, 13), (10, 13), (11, 13)):
    d.point((ox+x, y), fill=WOOD_L)
d.line([ox+4, 2, ox+13, 11], fill=(230, 230, 230))
for x, y in ((3, 10), (4, 11), (5, 12)):
    d.point((ox+x, y), fill=(154, 74, 56))  # leather grip wrap
def pixels(ox, px):
    """Hand-placed {(x, y): colour} with a 1px dark outline around it, clipped to its own 16px frame."""
    for x, y in px:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if 0 <= x+dx < 16 and 0 <= y+dy < 16 and (x+dx, y+dy) not in px:
                d.point((ox+x+dx, y+dy), fill=OUT)
    for (x, y), c in px.items():
        d.point((ox+x, y), fill=c)
# sword (frame 9): copper-bronze blade (light upper-left edge), dark crossguard, leather grip, bronze pommel
px = {}
for x in range(7, 13):
    px[(x, 14-x)] = (250, 200, 130)   # lit edge
    px[(x, 15-x)] = (212, 128, 62)
    px[(x+1, 15-x)] = (150, 82, 40)   # shaded edge
px.update({(13, 1): (250, 200, 130), (14, 1): (250, 200, 130), (13, 2): (212, 128, 62)})
for k in range(5):                    # crossguard, square to the blade
    px[(3+k, 7+k)] = (92, 70, 60)
px[(3, 7)] = (140, 112, 92); px[(4, 8)] = (122, 96, 80)
px.update({(4, 11): (176, 100, 60), (3, 12): (112, 60, 38), (4, 10): (140, 78, 48), (3, 11): (176, 100, 60)})
px.update({(1, 13): (232, 164, 92), (2, 13): (212, 128, 62), (1, 14): (212, 128, 62), (2, 14): (150, 82, 40)})
pixels(144, px)
# spear (frame 10): long shaft over the whole diagonal, red tie, leaf-shaped steel head
px = {}
for x in range(1, 9):
    px[(x, 15-x)] = WOOD_L if x % 3 else WOOD
for x, y in ((2, 14), (4, 12), (6, 10)):
    px[(x, y)] = WOOD                 # shaded side of the shaft
for y, xs in ((1, (12, 13, 14)), (2, (11, 12, 13, 14)), (3, (10, 11, 12, 13)), (4, (10, 11, 12, 13)), (5, (10, 11, 12)), (6, (9,))):
    for x in xs:
        px[(x, y)] = STEEL
for x, y in ((12, 1), (13, 1), (11, 2), (10, 3), (10, 4), (10, 5)):
    px[(x, y)] = (232, 238, 244)      # lit edge
for x, y in ((14, 2), (13, 3), (13, 4), (12, 5), (11, 5)):
    px[(x, y)] = STEEL_D
for x, y in ((11, 4), (12, 3), (13, 2)):
    px[(x, y)] = (138, 148, 162)      # midrib
px.update({(8, 7): (214, 62, 48), (9, 7): (214, 62, 48), (8, 6): (240, 100, 76), (9, 8): (160, 40, 36),
           (9, 9): (214, 62, 48), (9, 10): (160, 40, 36), (7, 6): (214, 62, 48)})
pixels(160, px)
im.save(os.path.join(ROOT, "assets", "sprites", "held_tools.png")); print("wrote held_tools.png")
#, "sprites", "held_tools.png")); print("wrote held_tools.png")

# The spear in the hand is longer than an icon: a flat 34x7 strip pointing right, held about a third from the butt.
sp = Image.new("RGBA", (34, 7), (0, 0, 0, 0)); s = ImageDraw.Draw(sp)
s.rectangle([0, 2, 26, 4], fill=OUT); s.line([1, 3, 26, 3], fill=WOOD_L)   # shaft
s.point((1, 3), fill=WOOD)
s.rectangle([24, 1, 25, 5], fill=(190, 60, 48)); s.point((23, 5), fill=(150, 44, 36))   # red tie
s.polygon([(26, 3), (28, 0), (33, 3), (28, 6)], fill=STEEL, outline=OUT)   # leaf head
s.line([28, 3, 31, 3], fill=(230, 236, 242)); s.line([28, 4, 30, 4], fill=STEEL_D)
sp.save(os.path.join(ROOT, "assets", "sprites", "spear_held.png")); print("wrote spear_held.png")
