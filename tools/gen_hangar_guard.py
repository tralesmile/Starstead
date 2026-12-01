#!/usr/bin/env python3
"""Vance hangar foot guard and keycard partition art for Starstead (original, CC0).

Run from repo root:  python3 tools/gen_hangar_guard.py
Writes assets/sprites/hangar_guard.png (256x192: rows down, left, up, right; columns idle, 6 walk frames, tool pose;
frames 32x48), assets/sprites/hangar_door.png (96x32: door shut, door open, partition panel) and a preview to /tmp.

The guard reuses the renderer of tools/gen_npcs.py (dark outlines, top-left light) with a slate security uniform,
a peaked cap and a cream keycard with a gold stripe clipped at his hip.
"""
import os, sys
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_npcs as n  # noqa: E402

g = n.g
SPR = os.path.join(g.ROOT, "assets", "sprites")


def guard_sheet():
    n.set_palette("tan", "black", ("#171b14", "#34402c", "#485638", "#5e6e48", "#7a8a5c"),
                  ("#12141a", "#22262f", "#30353f", "#414753"))
    n.STYLE["v"] = "short"
    n.STYLE["cap"] = True
    sheet = g.make_sheet().crop((0, 0, g.FW * 8, g.FH * 4)).convert("RGBA")
    # keycard on the hip, drawn on every frame where the hip faces the viewer's side (all four directions)
    d = ImageDraw.Draw(sheet)
    hip = {0: 19, 1: 15, 2: 10, 3: 14}   # card's left x inside the frame, per direction row
    for row in range(4):
        for col in range(8):
            ox, oy = col * g.FW + hip[row], row * g.FH + 31 + (1 if col in (2, 5) else 0)
            d.rectangle((ox, oy, ox + 4, oy + 5), fill=(30, 22, 18, 255))
            d.rectangle((ox + 1, oy + 1, ox + 3, oy + 4), fill=(244, 236, 205, 255))
            d.line((ox + 1, oy + 2, ox + 3, oy + 2), fill=(224, 168, 52, 255))
            d.point((ox + 3, oy + 4), fill=(176, 164, 134, 255))
    return sheet


OUT_C = (18, 20, 28, 255)
STEEL = [(44, 52, 66, 255), (66, 76, 94, 255), (92, 104, 124, 255), (128, 142, 164, 255), (176, 190, 208, 255)]


def box(d, x0, y0, x1, y1, base=2):
    """Outlined steel block lit from the top left."""
    d.rectangle((x0, y0, x1, y1), fill=STEEL[base], outline=OUT_C)
    d.line((x0 + 1, y0 + 1, x1 - 1, y0 + 1), fill=STEEL[base + 2])
    d.line((x0 + 1, y0 + 1, x0 + 1, y1 - 1), fill=STEEL[base + 1])
    d.line((x0 + 2, y1 - 1, x1 - 1, y1 - 1), fill=STEEL[base - 1])
    d.line((x1 - 1, y0 + 2, x1 - 1, y1 - 1), fill=STEEL[base - 1])


def mesh(d, x0, y0, x1, y1):
    """See-through wire mesh."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if (x + y) % 5 == 0 or (x - y) % 5 == 0:
                d.point((x, y), fill=STEEL[3] if x + y < x0 + y0 + 18 else STEEL[2])
            else:
                d.point((x, y), fill=(30, 38, 52, 90))


def door_sheet():
    im = Image.new("RGBA", (96, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for f, opened in ((0, False), (1, True)):
        ox = f * 32
        box(d, ox, 4, ox + 4, 31)          # posts and lintel
        box(d, ox + 27, 4, ox + 31, 31)
        box(d, ox, 2, ox + 31, 8)
        if not opened:
            box(d, ox + 5, 9, ox + 26, 31, 1)
            d.rectangle((ox + 8, 12, ox + 23, 18), fill=(34, 58, 78, 255), outline=OUT_C)
            d.line((ox + 9, 13, ox + 14, 13), fill=(150, 206, 224, 255))
            for x in range(ox + 7, ox + 25):   # hazard band
                for y in range(25, 29):
                    d.point((x, y), fill=(226, 180, 44, 255) if (x + y) % 6 < 3 else OUT_C)
            d.rectangle((ox + 20, 20, ox + 24, 23), fill=(236, 230, 204, 255), outline=OUT_C)   # card reader
        else:
            box(d, ox + 5, 9, ox + 8, 31, 1)   # leaf slid into the left post
            d.line((ox + 9, 31, ox + 26, 31), fill=STEEL[1])
        lamp = (90, 232, 110, 255) if opened else (236, 70, 56, 255)
        d.rectangle((ox + 13, 3, ox + 18, 7), fill=OUT_C)
        d.rectangle((ox + 14, 4, ox + 17, 6), fill=lamp)
        d.point((ox + 14, 4), fill=(255, 255, 255, 255))
    mesh(d, 66, 9, 93, 24)
    box(d, 64, 6, 95, 10)                  # top rail
    box(d, 64, 22, 95, 31, 1)              # solid foot plate
    box(d, 64, 6, 67, 31)
    d.point((70, 27), fill=STEEL[4])
    d.point((90, 27), fill=STEEL[4])
    return im


def main():
    guard = guard_sheet()
    door = door_sheet()
    guard.save(os.path.join(SPR, "hangar_guard.png"))
    door.save(os.path.join(SPR, "hangar_door.png"))
    pv = Image.new("RGBA", (g.FW * 8 * 4, (g.FH * 4 + 32) * 4), (72, 76, 88, 255))
    pv.alpha_composite(guard.resize((guard.width * 4, guard.height * 4), Image.NEAREST), (0, 0))
    pv.alpha_composite(door.resize((door.width * 4, door.height * 4), Image.NEAREST), (0, guard.height * 4))
    pv.save("/tmp/hangar_guard_preview.png")
    print("wrote hangar_guard.png", guard.size, "hangar_door.png", door.size)


if __name__ == "__main__":
    main()
