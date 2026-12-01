#!/usr/bin/env python3
"""Original pixel art for the meadow cross-country: rail-fence post and waving gate flags (dark outline, top-left light)."""
from PIL import Image

OUT = (46, 30, 22, 255)

def outline(im):
    src = im.copy()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if 0 <= x + dx < w and 0 <= y + dy < h and src.getpixel((x + dx, y + dy))[3] == 255:
                        im.putpixel((x, y), OUT)
                        break
    return im

def post():
    im = Image.new("RGBA", (10, 22), (0, 0, 0, 0))
    for y in range(3, 20):
        for x in range(2, 8):
            c = (181, 130, 74) if x < 4 else (150, 102, 58) if x < 6 else (112, 74, 44)
            if (x * 7 + y * 3) % 11 == 0:
                c = (96, 63, 38)
            im.putpixel((x, y), c + (255,))
    for x in range(2, 8):       # sawn top with growth rings
        im.putpixel((x, 2), (220, 178, 116, 255))
        im.putpixel((x, 3), (198, 152, 96, 255))
    im.putpixel((4, 2), (160, 112, 66, 255))
    for x, y in ((1, 20), (3, 20), (6, 20), (8, 20), (2, 19), (7, 19)):   # grass at the foot
        im.putpixel((x, y), (112, 158, 58, 255))
    return outline(im)

def flags():
    # frames: 0-1 the next gate (gold), 2-3 other gates (red), 4-5 start/finish (chequered)
    sheet = Image.new("RGBA", (16 * 6, 32), (0, 0, 0, 0))
    for f in range(6):
        im = Image.new("RGBA", (16, 32), (0, 0, 0, 0))
        for y in range(3, 30):
            im.putpixel((3, y), (206, 160, 100, 255))
            im.putpixel((4, y), (128, 86, 50, 255))
        im.putpixel((3, 2), (250, 226, 130, 255))
        im.putpixel((4, 2), (222, 176, 60, 255))
        wave = f % 2
        for x in range(5, 15):
            dy = [0, 0, 1, 1, 1, 0, 0, -1, -1, 0][(x - 5 + wave * 4) % 10]
            tall = 9 - (x - 5) // 3
            top = 4 + (x - 5) // 6 + dy
            for k in range(tall):
                if f < 2:
                    c = (255, 214, 72) if k < tall // 2 else (222, 160, 40)
                elif f < 4:
                    c = (214, 72, 56) if k < tall // 2 else (164, 46, 42)
                else:
                    c = (240, 236, 224) if ((x - 5) // 3 + k // 3) % 2 == 0 else (52, 46, 48)
                if dy > 0:
                    c = tuple(int(v * 0.86) for v in c)
                im.putpixel((x, top + k), c + (255,))
        for x, y in ((1, 30), (2, 29), (5, 29), (6, 30)):
            im.putpixel((x, y), (112, 158, 58, 255))
        sheet.paste(outline(im), (f * 16, 0))
    return sheet

if __name__ == "__main__":
    post().save("assets/sprites/xc_post.png")
    flags().save("assets/sprites/xc_flags.png")
