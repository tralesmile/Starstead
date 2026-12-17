#!/usr/bin/env python3
"""Washing-line garments (original, CC0): shirt, trousers, towel, stockings. 18x22 each, pegged at the top."""
from PIL import Image, ImageDraw

from gen_interior import OUT, shade, save

RED, BLUE, CREAM, GOLD, PEG = (190, 70, 56), (72, 108, 164), (232, 214, 170), (224, 170, 62), (150, 104, 56)


def garment(poly, col, detail):
    im = Image.new("RGBA", (18, 22), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon(poly, fill=col, outline=OUT)
    detail(d, col)
    for x in detail.pegs:
        d.rectangle([x - 1, 0, x, 3], fill=PEG, outline=OUT)
    return im


def shirt(d, c):
    d.line([8, 4, 8, 15], fill=shade(c, 0.75))
    for y in (6, 9, 12):
        d.point((10, y), fill=CREAM)
    d.line([6, 3, 8, 5], fill=shade(c, 1.3))
    d.line([10, 3, 8, 5], fill=shade(c, 1.3))
    d.line([5, 15, 12, 15], fill=shade(c, 0.75))


def trousers(d, c):
    d.line([5, 4, 12, 4], fill=shade(c, 1.35))
    d.line([6, 6, 6, 16], fill=shade(c, 1.2))
    d.line([10, 7, 10, 17], fill=shade(c, 0.75))


def towel(d, c):
    for y, k in ((11, RED), (13, RED)):
        d.line([4, y, 13, y], fill=k)
    d.line([4, 3, 4, 16], fill=shade(c, 1.08))
    d.line([12, 4, 12, 16], fill=shade(c, 0.85))


def socks(d, c):
    for x in (3, 11):
        d.line([x + 1, 5, x + 3, 5], fill=CREAM)
        d.line([x + 1, 7, x + 3, 7], fill=shade(c, 0.8))


shirt.pegs, trousers.pegs, towel.pegs, socks.pegs = (5, 13), (6, 12), (5, 13), (6, 14)

if __name__ == "__main__":
    sheet = Image.new("RGBA", (72, 22), (0, 0, 0, 0))
    sheet.paste(garment([(5, 2), (12, 2), (17, 6), (15, 10), (13, 8), (13, 16), (4, 16), (4, 8), (2, 10), (0, 6)], RED, shirt), (0, 0))
    sheet.paste(garment([(4, 2), (13, 2), (14, 20), (10, 20), (9, 9), (8, 9), (7, 20), (3, 20)], BLUE, trousers), (18, 0))
    sheet.paste(garment([(3, 2), (14, 2), (14, 17), (3, 17)], CREAM, towel), (36, 0))
    im = Image.new("RGBA", (18, 22), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for x in (3, 11):
        d.polygon([(x, 2), (x + 4, 2), (x + 4, 11), (x + 2, 14), (x - 2, 14), (x - 2, 11), (x, 10)], fill=GOLD, outline=OUT)
    socks(d, GOLD)
    for x in socks.pegs:
        d.rectangle([x - 1, 0, x, 3], fill=PEG, outline=OUT)
    sheet.paste(im, (54, 0))
    save(sheet, "washing.png")
