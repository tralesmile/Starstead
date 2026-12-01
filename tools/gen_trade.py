#!/usr/bin/env python3
"""Price board art (original, CC0). Deterministic.
trade_board.png 48x52: a shingled little roof on two posts, a plank board with pinned price slips,
a gold coin medallion on top and a strapped export crate with a sack at its foot."""
import os
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = (42, 26, 16, 255)
WOOD = [(96, 60, 32, 255), (138, 90, 52, 255), (166, 112, 63, 255), (200, 146, 86, 255)]
SHINGLE = [(56, 96, 104, 255), (76, 124, 128, 255), (110, 160, 156, 255)]
PAPER = (240, 224, 176, 255)
INK = (110, 80, 52, 255)
GOLD = [(176, 122, 36, 255), (234, 186, 66, 255), (255, 232, 140, 255)]

def board():
    im = Image.new("RGBA", (48, 52), (0, 0, 0, 0))
    ov = Image.new("RGBA", (48, 52), (0, 0, 0, 0)); od = ImageDraw.Draw(ov)
    od.ellipse([3, 43, 45, 51], fill=(30, 20, 12, 70)); im.alpha_composite(ov)
    d = ImageDraw.Draw(im)
    for x in (6, 38):   # posts, lit on the left
        d.rectangle([x, 12, x + 3, 47], fill=WOOD[1], outline=OUT)
        d.line([x + 1, 13, x + 1, 46], fill=WOOD[3])
    # plank panel
    d.rectangle([4, 15, 43, 37], fill=WOOD[2], outline=OUT)
    for y in (22, 30):
        d.line([5, y, 42, y], fill=WOOD[0])
        d.line([5, y + 1, 42, y + 1], fill=WOOD[3])
    # pinned slips with price lines and a red pin each
    for box, lines in (([7, 18, 18, 32], 4), ([20, 17, 30, 28], 3), ([32, 19, 41, 34], 4)):
        d.rectangle(box, fill=PAPER, outline=OUT)
        for k in range(lines):
            y = box[1] + 4 + k * 3
            if y < box[3] - 1:
                d.line([box[0] + 2, y, box[2] - 2 - (k % 2) * 2, y], fill=INK)
        cx = (box[0] + box[2]) // 2
        d.rectangle([cx - 1, box[1], cx, box[1] + 1], fill=(190, 54, 40, 255))
    # up and down price arrows under the middle slip
    d.polygon([(22, 34), (24, 30), (26, 34)], fill=(62, 150, 48, 255))
    d.polygon([(27, 31), (31, 31), (29, 35)], fill=(190, 54, 40, 255))
    # shingled roof
    d.polygon([(8, 6), (39, 6), (46, 15), (1, 15)], fill=SHINGLE[1], outline=OUT)
    for row, y in enumerate((9, 12)):
        d.line([5 - row, y, 42 + row, y], fill=SHINGLE[0])
        for x in range(7 + row * 3, 42, 6):
            d.line([x, y - 2, x, y], fill=SHINGLE[0])
    d.line([9, 7, 38, 7], fill=SHINGLE[2])
    # coin medallion on the ridge
    d.ellipse([18, 0, 29, 11], fill=GOLD[1], outline=OUT)
    d.arc([20, 2, 27, 9], 180, 290, fill=GOLD[2])
    d.line([23, 3, 23, 8], fill=GOLD[0]); d.line([22, 4, 25, 4], fill=GOLD[0]); d.line([22, 7, 25, 7], fill=GOLD[0])
    # export crate with iron straps and a tied sack
    d.rectangle([29, 39, 43, 49], fill=WOOD[2], outline=OUT)
    d.line([30, 40, 42, 40], fill=WOOD[3])
    d.line([30, 44, 42, 44], fill=WOOD[0])
    for x in (32, 39):
        d.line([x, 40, x, 48], fill=(80, 84, 92, 255), width=2)
    d.ellipse([9, 40, 20, 50], fill=(188, 160, 108, 255), outline=OUT)
    d.polygon([(12, 41), (14, 37), (17, 41)], fill=(188, 160, 108, 255), outline=OUT)
    d.line([12, 41, 17, 41], fill=(130, 70, 40, 255))
    d.line([11, 43, 12, 47], fill=(220, 196, 144, 255))
    return im

if __name__ == "__main__":
    board().save(os.path.join(ROOT, "assets/sprites/trade_board.png"))
    print("trade board art written")
