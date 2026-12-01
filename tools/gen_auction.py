#!/usr/bin/env python3
"""Halden fish auction art (original, CC0). Deterministic.
auction_stand.png 64x64: striped awning on two posts over a lectern with a gavel block and a crate of iced fish.
auction_buyers.png 128x32: four 32x32 buyer busts (fishmonger, cafe cook, hotel buyer, collector)."""
import os
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = (42, 26, 16, 255)
WOOD = [(110, 70, 38), (138, 90, 52), (166, 112, 63), (196, 140, 82)]
CLOTH = [(150, 46, 40), (190, 66, 50), (232, 220, 190), (250, 244, 222)]
FISH = [(92, 116, 140), (150, 180, 198), (226, 240, 248)]

def stand():
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    ov = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); od = ImageDraw.Draw(ov)
    od.ellipse([4, 54, 60, 63], fill=(30, 20, 12, 70)); im.alpha_composite(ov)
    d = ImageDraw.Draw(im)
    for x in (6, 54):  # posts, lit on the left
        d.rectangle([x, 12, x + 4, 58], fill=WOOD[1], outline=OUT)
        d.line([x + 1, 13, x + 1, 57], fill=WOOD[3])
    # awning: sloped striped cloth with a scalloped hem
    d.polygon([(8, 4), (56, 4), (62, 17), (2, 17)], fill=CLOTH[1], outline=OUT)
    for i in range(6):
        t0, t1 = 8 + i * 8, 12 + i * 8
        b0, b1 = 2 + i * 10, 7 + i * 10
        d.polygon([(t0 + 4, 5), (t1 + 4, 5), (b1 + 5, 16), (b0 + 5, 16)], fill=CLOTH[3])
    for i in range(6):
        x = 2 + i * 10
        c = CLOTH[0] if i % 2 == 0 else CLOTH[2]
        d.pieslice([x, 12, x + 10, 22], 0, 180, fill=c, outline=OUT)
    d.line([3, 17, 61, 17], fill=OUT)
    d.line([9, 5, 55, 5], fill=(236, 120, 92, 255))
    # lectern
    d.rectangle([14, 34, 38, 58], fill=WOOD[1], outline=OUT)
    d.rectangle([17, 39, 35, 54], fill=WOOD[0], outline=OUT)
    d.line([15, 35, 15, 57], fill=WOOD[3])
    d.polygon([(11, 30), (41, 30), (39, 35), (13, 35)], fill=WOOD[3], outline=OUT)
    # brass fish badge
    d.ellipse([21, 44, 29, 49], fill=(222, 176, 70, 255), outline=OUT)
    d.polygon([(29, 46), (33, 43), (33, 50)], fill=(222, 176, 70, 255), outline=OUT)
    d.point((23, 45), fill=OUT)
    # gavel on its block
    d.rectangle([17, 27, 26, 30], fill=WOOD[0], outline=OUT)
    d.line([24, 26, 34, 22], fill=OUT, width=3); d.line([24, 26, 34, 22], fill=WOOD[3])
    d.rectangle([19, 22, 25, 26], fill=WOOD[2], outline=OUT)
    # iced fish crate
    d.rectangle([40, 46, 56, 58], fill=WOOD[2], outline=OUT)
    d.line([41, 52, 55, 52], fill=WOOD[0])
    d.ellipse([40, 41, 56, 49], fill=(214, 236, 244, 255), outline=OUT)
    for fx, fy in ((42, 42), (47, 39), (45, 45)):
        d.ellipse([fx, fy, fx + 8, fy + 4], fill=FISH[1], outline=OUT)
        d.line([fx + 2, fy + 1, fx + 5, fy + 1], fill=FISH[2])
        d.polygon([(fx + 8, fy + 2), (fx + 11, fy), (fx + 11, fy + 4)], fill=FISH[0], outline=OUT)
    return im

def bust(coat, skin, hair, hat):
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.pieslice([4, 19, 28, 43], 180, 360, fill=coat[0], outline=OUT)
    d.pieslice([6, 21, 22, 41], 180, 280, fill=coat[1])
    d.line([4, 31, 28, 31], fill=OUT)
    d.ellipse([9, 6, 23, 22], fill=skin[0], outline=OUT)
    d.ellipse([10, 8, 18, 17], fill=skin[1])
    for x in (13, 19):
        d.rectangle([x, 13, x, 15], fill=OUT)
    d.line([14, 18, 18, 18], fill=(130, 70, 50, 255))
    if hat == "cap":       # fishmonger: flat cap, big moustache, apron straps
        d.pieslice([8, 3, 24, 15], 180, 360, fill=(64, 92, 120, 255), outline=OUT)
        d.rectangle([8, 9, 26, 10], fill=(44, 66, 90, 255))
        d.line([12, 17, 20, 17], fill=hair, width=2)
        d.rectangle([11, 25, 21, 30], fill=(232, 224, 204, 255), outline=OUT)
        d.line([11, 25, 9, 22], fill=(232, 224, 204, 255)); d.line([21, 25, 23, 22], fill=(232, 224, 204, 255))
    elif hat == "chef":    # cafe cook: tall white hat
        for box in ([9, 0, 17, 8], [14, 0, 23, 8]):
            d.ellipse(box, fill=(250, 248, 240, 255), outline=OUT)
        d.rectangle([11, 5, 21, 9], fill=(238, 234, 222, 255), outline=OUT)
        d.line([9, 12, 9, 19], fill=hair, width=2); d.line([23, 12, 23, 19], fill=hair, width=2)
        for y in (25, 28):
            d.point((14, y), fill=OUT); d.point((18, y), fill=OUT)
    elif hat == "bun":     # hotel buyer: hair in a bun, collar and brooch
        d.ellipse([12, 0, 20, 7], fill=hair, outline=OUT)
        d.pieslice([8, 5, 24, 19], 180, 360, fill=hair, outline=OUT)
        d.line([9, 12, 9, 18], fill=hair, width=2); d.line([23, 12, 23, 18], fill=hair, width=2)
        d.polygon([(12, 22), (16, 27), (20, 22)], fill=(240, 236, 226, 255), outline=OUT)
        d.rectangle([15, 26, 17, 28], fill=(234, 186, 66, 255))
    else:                  # collector: top hat, monocle, bow tie
        d.rectangle([11, 0, 21, 8], fill=(52, 44, 58, 255), outline=OUT)
        d.rectangle([12, 6, 20, 7], fill=(170, 60, 70, 255))
        d.rectangle([7, 8, 25, 9], fill=(52, 44, 58, 255), outline=OUT)
        d.ellipse([17, 12, 22, 17], outline=(234, 186, 66, 255))
        d.line([22, 16, 24, 24], fill=(234, 186, 66, 255))
        d.polygon([(12, 22), (16, 24), (12, 26)], fill=(170, 60, 70, 255), outline=OUT)
        d.polygon([(20, 22), (16, 24), (20, 26)], fill=(170, 60, 70, 255), outline=OUT)
    return im

def buyers():
    sheet = Image.new("RGBA", (128, 32), (0, 0, 0, 0))
    looks = [
        ([(90, 118, 96, 255), (118, 150, 122, 255)], [(214, 160, 118, 255), (236, 188, 146, 255)], (92, 60, 40, 255), "cap"),
        ([(222, 218, 208, 255), (248, 246, 238, 255)], [(166, 112, 78, 255), (190, 136, 98, 255)], (44, 30, 24, 255), "chef"),
        ([(82, 74, 128, 255), (108, 100, 160, 255)], [(226, 178, 140, 255), (244, 204, 168, 255)], (150, 76, 40, 255), "bun"),
        ([(66, 56, 66, 255), (92, 82, 94, 255)], [(220, 176, 146, 255), (238, 198, 168, 255)], (180, 180, 184, 255), "top"),
    ]
    for i, l in enumerate(looks):
        sheet.alpha_composite(bust(*l), (i * 32, 0))
    return sheet

if __name__ == "__main__":
    stand().save(os.path.join(ROOT, "assets/sprites/auction_stand.png"))
    buyers().save(os.path.join(ROOT, "assets/sprites/auction_buyers.png"))
    print("auction art written")
