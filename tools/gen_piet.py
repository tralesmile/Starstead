#!/usr/bin/env python3
"""Old Piet, the cellmate, sat on the edge of the bunk (original, CC0).

Run from repo root:  python3 tools/gen_piet.py
Writes assets/sprites/jail_piet.png: 2 frames of 32x48 (breathing in / out), boots on the bottom row.

Head and shoulders come from the villager renderer (gen_npcs / gen_player_hd) so he matches the townsfolk;
the lap, hanging shins, boots, hands on knees and white beard are drawn here.
"""
import os, sys
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_npcs as n  # noqa: E402

OUT = os.path.join(n.ROOT, "assets", "sprites", "jail_piet.png")
LINE = "#1c1410"
PANTS = ("#2c3450", "#3e4a6c", "#586690")       # shade, mid, lit (slate, to stand off the wooden bunk)
BOOT = ("#2e1e14", "#4a3020", "#6a462c")
SKIN = ("#c08060", "#dca27c", "#eebe98")
BEARD = ("#9a9aa2", "#cfcfd4", "#f0f0f0")


SIT = 4


def upper():
    n.set_palette("fair", "grey", ("#1c2616", "#3c4e2c", "#50663a", "#667e4a", "#80985e"),
                  ("#1c160e", "#30261a", "#443626", "#5a4834"))
    n.STYLE["v"] = "short"
    n.STYLE["cap"] = False
    return n.g.make_sheet().crop((0, 0, 32, 36))   # idle, facing the front; down to the belt


def lower(d):
    # short shins under splayed knees, boots turned out
    for x0 in (8, 19):
        d.rectangle([x0, 42, x0 + 4, 46], fill=PANTS[0], outline=LINE)
        d.line([x0 + 1, 43, x0 + 1, 45], fill=PANTS[1])
    for x0 in (6, 18):
        d.rectangle([x0, 45, x0 + 7, 47], fill=BOOT[1], outline=LINE)
        d.line([x0 + 1, 46, x0 + 5, 46], fill=BOOT[2])
    # the lap, thighs coming towards us: wider than his shoulders, lit on top, round knees
    d.rectangle([8, 38, 23, 41], fill=PANTS[0], outline=LINE)
    for x0 in (4, 19):
        d.ellipse([x0, 37, x0 + 8, 43], fill=PANTS[1], outline=LINE)
        d.line([x0 + 2, 38, x0 + 6, 38], fill=PANTS[2])
        d.line([x0 + 3, 39, x0 + 5, 39], fill=PANTS[2])


def hands(d, breath):
    for x0 in (9, 18):   # resting on his knees
        d.rectangle([x0, 36, x0 + 4, 39], fill=SKIN[1], outline=LINE)
        d.line([x0 + 1, 37, x0 + 3, 37], fill=SKIN[2])


def beard(d):
    d.polygon([(11, 20), (13, 22), (18, 22), (20, 20), (21, 23), (19, 27), (16, 29), (13, 28), (11, 25)],
              fill=BEARD[1], outline=BEARD[0])
    d.line([13, 21, 18, 21], fill=BEARD[2])          # moustache
    d.line([14, 23, 17, 23], fill="#7a4634")         # mouth
    d.line([13, 25, 14, 27], fill=BEARD[2])
    d.line([17, 26, 18, 24], fill=BEARD[0])
    for x in (12, 13, 18, 19):                       # bushy brows
        d.point([x, 17], fill=BEARD[2])


def frame(breath):
    body = upper()
    bd = ImageDraw.Draw(body)
    beard(bd)
    # the villager's hanging hands go; the forearms reach to the knees instead
    for box in ([6, 32, 9, 35], [22, 32, 25, 35]):
        bd.rectangle(box, fill=(0, 0, 0, 0))
    im = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
    lower(ImageDraw.Draw(im))
    torso = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
    torso.paste(body.crop((0, 0, 32, 35)), (0, SIT + breath))   # sat down: head and chest 4 rows lower
    im.alpha_composite(torso)
    hands(ImageDraw.Draw(im), breath)
    return im


def main():
    sheet = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    for i in range(2):
        sheet.paste(frame(i), (i * 32, 0))
    sheet.save(OUT)
    print("wrote", os.path.relpath(OUT, n.ROOT), sheet.size)
    if len(sys.argv) > 1:
        sheet.resize((512, 384), Image.NEAREST).save(sys.argv[1])


if __name__ == "__main__":
    main()
