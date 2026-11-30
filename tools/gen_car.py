#!/usr/bin/env python3
"""Renders the car as a tiny voxel model at 32 headings (3/4 view: height lifts pixels up the screen).
Three sheets of 8x4 frames (80x76 each) so the body can lean on its springs and take any paint:
  car_wheels.png  tyres + soft contact shadow (stays on the road)
  car_paint.png   painted panels in light greys (tinted by GarageModel.PAINTS in game)
  car_trim.png    glass, chrome, lamps, seams (never tinted, drawn over the paint)
All original art."""
import math, os
from PIL import Image, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
SPR = os.path.join(ROOT, "assets", "sprites")
FW, FH, DIRS, COLS = 80, 76, 32, 8
CX, CY = 40, 44          # screen pixel of the ground point under the car's centre
SS = 2                   # supersample, then majority-vote down for clean pixels
OUT = (24, 18, 22, 255)

# model space: x forward, y right, z up (pixels)
def rbox(x, y, x0, x1, hw, r):
    """inside a rounded rectangle [x0,x1] x [-hw,hw]"""
    if x < x0 or x > x1 or abs(y) > hw:
        return False
    dx = max(x0 + r - x, x - (x1 - r), 0.0)
    dy = max(abs(y) - (hw - r), 0.0)
    return dx * dx + dy * dy <= r * r

def wheel(x, y, z):
    for wx in (-17.0, 17.0):
        if (x - wx) ** 2 + (z - 5.0) ** 2 <= 31.0 and 11.0 <= abs(y) <= 16.2:
            hub = abs(y) > 14.6 and (x - wx) ** 2 + (z - 5.0) ** 2 <= 6.0
            return "hub" if hub else "tyre"
    return None

def body(x, y, z):
    """material of the sprung body at a model point, or None"""
    # lower shell with wheel arches
    if 4 <= z <= 12 and rbox(x, y, -29, 29, 15 if z < 11 else 14, 7):
        for wx in (-17.0, 17.0):
            if (x - wx) ** 2 + (z - 5.0) ** 2 <= 49.0 and abs(y) >= 10.5:
                return None
        if x > 27 and 7 <= z <= 10 and 6 <= abs(y) <= 12:
            return "head"
        if x < -27 and 8 <= z <= 11 and 7 <= abs(y) <= 13:
            return "tail"
        if z <= 5.5 and (x > 25 or x < -25):
            return "chrome"
        if x > 27.5 and 5.5 < z <= 8 and abs(y) < 5:
            return "grille"
        if z > 10.5 and (abs(x - 11.5) < 0.6 or abs(x + 17.5) < 0.6) and abs(y) < 11:
            return "seam"
        if abs(abs(y) - 14.5) < 0.8 and (abs(x + 1.0) < 0.5 or abs(x - 10.0) < 0.5) and z > 6:
            return "seam"
        if abs(y) > 14.2 and -7 < x < -3 and 9 < z <= 10.2:
            return "chrome"
        return "paint"
    # mirrors
    if 12 <= z <= 14 and 8 <= x <= 10.5 and 14 <= abs(y) <= 17:
        return "paint"
    # cabin: tapers as it rises
    if 12 < z <= 20:
        t = (z - 12) / 8.0
        x0, x1, hw = -17.0 + 4.0 * t, 12.0 - 7.0 * t, 13.0 - 2.5 * t
        if rbox(x, y, x0, x1, hw, 4):
            if z > 18.6:
                return "paint"                      # roof
            if x > x1 - 2.4:
                return "glass" if abs(y) < hw - 1.6 else "paint"
            if x < x0 + 2.2:
                return "glass" if abs(y) < hw - 1.8 else "paint"
            if abs(y) > hw - 1.6 and 13 < z and not (-3.0 < x < -1.0) and x0 + 3.4 < x < x1 - 3.2:
                return "glass"
            return "paint"
    return None

COL = {  # (top, lit side, shaded side)
    "paint": [(238, 238, 238), (200, 200, 200), (142, 142, 148)],
    "glass": [(150, 212, 232), (104, 160, 190), (60, 96, 128)],
    "chrome": [(206, 210, 216), (164, 168, 178), (108, 112, 124)],
    "grille": [(66, 62, 70), (52, 48, 56), (38, 34, 42)],
    "seam": [(120, 118, 124), (104, 102, 108), (84, 82, 90)],
    "head": [(255, 246, 190), (255, 232, 140), (226, 190, 96)],
    "tail": [(255, 106, 86), (224, 56, 48), (160, 34, 36)],
    "tyre": [(58, 54, 60), (40, 36, 42), (28, 26, 32)],
    "hub": [(214, 216, 222), (178, 180, 190), (126, 128, 140)],
}

def cast(angle, parts):
    """returns {(sx,sy): (material, shade)}: shade 0 top, 1 lit side, 2 shaded side"""
    ca, sa = math.cos(angle), math.sin(angle)
    W, H = FW * SS, FH * SS
    buf = {}
    for layer in range(0, 21 * SS + 1):
        z = layer / SS
        lift = int(round(z * 0.85 * SS))
        for py in range(H):
            gy = (py + lift + 0.5) / SS - CY
            if gy * gy > 36 * 36:
                continue
            for px in range(W):
                gx = (px + 0.5) / SS - CX
                if gx * gx + gy * gy > 36 * 36:
                    continue
                mx = gx * ca + gy * sa
                my = -gx * sa + gy * ca
                mat = None
                for fn in parts:
                    mat = fn(mx, my, z)
                    if mat:
                        break
                if not mat:
                    continue
                top = True
                for fn in parts:
                    if fn(mx, my, z + 1.0):
                        top = False
                        break
                shade = 0
                if not top:
                    # side face: find the outward normal to light it from the top left
                    nx = ny = 0.0
                    for k in range(8):
                        a = k * math.pi / 4
                        ox, oy = math.cos(a) * 1.8, math.sin(a) * 1.8
                        if not any(fn(mx + ox, my + oy, z) for fn in parts):
                            nx += ox; ny += oy
                    wx, wy = nx * ca - ny * sa, nx * sa + ny * ca
                    shade = 1 if (-0.8 * wx - 0.3 * wy) > 0 or (nx == 0 and ny == 0) else 2
                buf[(px, py)] = (mat, shade)
    out = {}
    for y in range(FH):
        for x in range(FW):
            got = [buf[k] for k in ((x * SS + i, y * SS + j) for i in range(SS) for j in range(SS)) if k in buf]
            if len(got) >= 2:
                out[(x, y)] = max(set(got), key=lambda g: (got.count(g), g[0] != "paint", g))
    return out

def colour(mat, shade, x, y):
    if mat == "glass":                              # flat pane with two diagonal sky streaks (no terrace banding)
        k = (x + y) % 19
        c = (186, 230, 244) if k < 3 else ((150, 206, 228) if k < 5 else (104, 164, 194))
        return (c[0], c[1], c[2], 255)
    c = COL[mat][shade]
    return (c[0], c[1], c[2], 255)

def outline(img, mask):
    for y in range(FH):
        for x in range(FW):
            if (x, y) in mask:
                continue
            if any((x + dx, y + dy) in mask for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                img.putpixel((x, y), OUT)

def shadow(angle):
    ca, sa = math.cos(angle), math.sin(angle)
    im = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    for y in range(FH):
        for x in range(FW):
            gx, gy = x + 0.5 - CX - 2, y + 0.5 - CY - 2
            mx, my = gx * ca + gy * sa, -gx * sa + gy * ca
            if rbox(mx, my, -30, 30, 17, 9):
                im.putpixel((x, y), (10, 14, 18, 92))
    return im.filter(ImageFilter.GaussianBlur(1.0))

def frames(i):
    a = i * math.tau / DIRS
    full = cast(a, [body, wheel])
    wh = cast(a, [wheel])
    wheels, paint, trim = shadow(a), Image.new("RGBA", (FW, FH)), Image.new("RGBA", (FW, FH))
    w_img = Image.new("RGBA", (FW, FH))
    for (x, y), (m, s) in wh.items():
        w_img.putpixel((x, y), colour(m, s, x, y))
    outline(w_img, wh)
    wheels.alpha_composite(w_img)
    sprung = {}
    for k, (m, s) in full.items():
        if m in ("tyre", "hub"):
            continue
        sprung[k] = (m, s)
        (paint if m == "paint" else trim).putpixel(k, colour(m, s, *k))
    # outline + a crisp edge wherever a roof or bonnet drops to a lower panel
    outline(trim, sprung)
    for (x, y), (m, s) in sprung.items():
        below = sprung.get((x, y + 1))
        if m == "paint" and s == 0 and below and below[0] == "paint" and below[1] != 0:
            paint.putpixel((x, y), (255, 255, 255, 255))
    return wheels, paint, trim

def main():
    sheets = [Image.new("RGBA", (FW * COLS, FH * (DIRS // COLS))) for _ in range(3)]
    for i in range(DIRS):
        for sheet, f in zip(sheets, frames(i)):
            sheet.paste(f, ((i % COLS) * FW, (i // COLS) * FH))
    for sheet, name in zip(sheets, ("car_wheels.png", "car_paint.png", "car_trim.png")):
        sheet.save(os.path.join(SPR, name))
        print("wrote", name)

if __name__ == "__main__":
    main()
