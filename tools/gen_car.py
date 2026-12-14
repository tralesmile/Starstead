#!/usr/bin/env python3
"""Renders the car as a tiny voxel model at 32 headings (3/4 view: height lifts pixels up the screen).
Three sheets of 8x4 frames (80x76 each) so the body can lean on its springs and take any paint:
  car_wheels.png  tyres + soft contact shadow (stays on the road)
  car_paint.png   painted panels in light greys (tinted by GarageModel.PAINTS in game)
  car_trim.png    glass, chrome, lamps, seams (never tinted, drawn over the paint)
The sedan uses 80x76 frames. The other styles (pickup, van, taxi, police) write car_<style>_<layer>.png with
taller frames (80x90, van 80x94); VehicleStyles holds the matching draw offset (frame_h / 2 - ground row).
Run with style names to redraw only those: python3 tools/gen_car.py van
All original art."""
import math, os, sys
from PIL import Image, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
SPR = os.path.join(ROOT, "assets", "sprites")
FW, FH, DIRS, COLS = 80, 76, 32, 8
CX, CY = 40, 44          # screen pixel of the ground point under the car's centre
SS = 2                   # supersample, then majority-vote down for clean pixels
FRAMES = {"sedan": (76, 44), "van": (94, 60)}   # (frame height, ground row); every other style uses TALL
TALL = (90, 56)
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

# ---- other body styles (same voxel renderer) ---------------------------------------------------------------

def wheels_at(wb):
    def fn(x, y, z):
        for wx in (-wb, wb):
            if (x - wx) ** 2 + (z - 5.0) ** 2 <= 31.0 and 11.0 <= abs(y) <= 16.2:
                hub = abs(y) > 14.6 and (x - wx) ** 2 + (z - 5.0) ** 2 <= 6.0
                return "hub" if hub else "tyre"
        return None
    return fn

def in_arch(x, y, z, wb):
    return abs(y) >= 10.5 and any((x - wx) ** 2 + (z - 5.0) ** 2 <= 49.0 for wx in (-wb, wb))

def box(x, y, z, x0, x1, y0, y1, z0, z1):
    return x0 <= x <= x1 and y0 <= y <= y1 and z0 < z <= z1

def truck_cargo(x, y, z):
    """what rides in the pickup bed: a slatted crate, a tied grain sack and a red fuel can"""
    if box(x, y, z, -26, -16, -10, 0.5, 8, 18.5):
        edge = x < -24.8 or x > -17.2 or y < -8.8 or y > -0.7
        if z > 17.4:
            return "crated" if edge or abs(y + 4.75) < 0.6 else "crate"
        return "crated" if abs(z - 13.5) < 0.6 or ((x < -24.6 or x > -17.4) and (y < -8.6 or y > -0.9)) else "crate"
    if (x + 11.0) ** 2 / 22.0 + (y - 5.0) ** 2 / 26.0 + (max(z - 9.0, 0) ** 2) / 52.0 <= 1.0 and z > 8:
        return "sack"
    if box(x, y, z, -11.8, -10.2, 4.2, 5.8, 15, 18):
        return "sackd"
    if box(x, y, z, -25, -19, 4, 10, 8, 14.5):
        return "chrome" if z > 13.4 and -23 < x < -21 else "can"
    return None

def pickup_body(x, y, z):
    if 4 <= z <= 14 and rbox(x, y, -31, 31, 15 if z < 12 else 14, 5):
        if in_arch(x, y, z, 19.0):
            return None
        bed = -28.4 < x < -5.6 and abs(y) < 11.6
        if bed and z > 8.8:
            return truck_cargo(x, y, z)
        if x < -5.0 or x > 14.0 or z <= 13:     # bed walls stand a little proud of the bonnet
            if x > 29 and 7 <= z <= 10.5 and 6 <= abs(y) <= 12:
                return "head"
            if x < -29 and 8 <= z <= 13 and 11 <= abs(y) <= 14:
                return "tail"
            if z <= 6 and (x > 27 or x < -27):
                return "chrome"
            if x > 29.2 and 6 < z <= 11 and abs(y) < 5.5:
                return "grille"
            if bed and z > 7.8:
                return "liner" if int((y + 30) // 3) % 2 else "linerd"
            if z > 13 and -28.4 > x > -31:
                return "chrome"                   # tailgate cap
            if z > 13 and x < -5:
                return "paint" if abs(y) > 11.6 or x > -5.6 else None
            if x > 14.0 and z > 13:
                return None
            if z > 11.8 and abs(x - 16.0) < 0.6 and abs(y) < 11:
                return "seam"
            if abs(abs(y) - 14.5) < 0.8 and (abs(x + 4.0) < 0.5 or abs(x - 11.0) < 0.5) and z > 6:
                return "seam"
            if abs(y) > 14.2 and -1 < x < 3 and 9.5 < z <= 10.8:
                return "chrome"
            return "paint"
    c = truck_cargo(x, y, z)
    if c and -28.4 < x < -5.6:
        return c
    if 13 <= z <= 15.5 and 11 <= x <= 13.5 and 14 <= abs(y) <= 17:
        return "paint"
    if 13 < z <= 23:                               # single cab, upright back
        t = (z - 13) / 10.0
        x0, x1, hw = -5.0 + 0.8 * t, 15.0 - 6.0 * t, 14.0 - 2.4 * t
        if rbox(x, y, x0, x1, hw, 3.5):
            if z > 21.4:
                return "paint"
            if x > x1 - 2.4:
                return "glass" if abs(y) < hw - 1.6 else "paint"
            if x < x0 + 2.0:
                return "glass" if abs(y) < hw - 2.4 and 15.5 < z < 20.5 else "paint"
            if abs(y) > hw - 1.6 and 14.5 < z and x0 + 3.2 < x < x1 - 3.0:
                return "glass"
            return "paint"
    return None

def van_body(x, y, z):
    if 4 <= z <= 13 and rbox(x, y, -31, 31, 15, 5):
        if in_arch(x, y, z, 19.0):
            return None
        if x > 29 and 8 <= z <= 11.5 and 6 <= abs(y) <= 12:
            return "head"
        if x < -29.2 and 8 <= z <= 13 and 11 <= abs(y) <= 14:
            return "tail"
        if z <= 6 and (x > 27 or x < -27):
            return "chrome"
        if x > 29.2 and 6 < z <= 10 and abs(y) < 5.5:
            return "grille"
        if z > 11.6 and abs(x - 26.0) < 0.6 and abs(y) < 11:
            return "seam"
        if abs(y) > 14.0 and any(abs(x - k) < 0.55 for k in (-15.0, 6.0, 20.0)) and z > 6:
            return "seam"
        if x < -29.4 and abs(y) < 0.6 and z > 6:
            return "seam"
        if abs(y) > 14.0 and (2 < x < 5 or 16 < x < 19) and 10 < z <= 11.4:
            return "grille"
        return "paint"
    if 15 <= z <= 19 and 19 <= x <= 22 and 14 <= abs(y) <= 17.2:
        return "grille"                            # truck-style door mirrors
    if 13 < z <= 28:
        x1 = 27.5 - max(z - 14.0, 0.0) * 0.68
        hw = 15.0 - max(z - 25.0, 0.0) * 0.55
        if rbox(x, y, -31, x1, hw, 3):
            if z > 26.4:                           # ribbed roof
                if abs(y) < 10.5 and any(abs(x - k) < 0.8 for k in (-23.0, -15.0, -7.0, 1.0)):
                    return "rib"
                return "paint"
            if x > x1 - 2.8 and x > 10:
                return "glass" if abs(y) < hw - 1.8 and 15 < z < 25 else "paint"
            side = abs(y) > hw - 1.5
            if side and 16 < z <= 23.5 and 8.5 < x < x1 - 3.4:
                return "glass"
            if x < -29.0 and 18 < z <= 23 and 2.0 < abs(y) < 10.5:
                return "glass"
            if x < -29.4 and abs(y) < 0.6:
                return "seam"
            if side:
                if -12.5 < x < -3.5 and 17.5 < z <= 23.5:   # our little parcel mark
                    return "twine" if abs(x + 8.0) < 0.8 or z > 22.0 else "parcel"   # taped box
                if -29 < x < 6 and 13.8 < z <= 16.2:
                    return "stripe"
                if any(abs(x - k) < 0.55 for k in (-15.0, 6.0)):
                    return "seam"
            return "paint"
    return None

def taxi_body(x, y, z):
    if 20 < z <= 25 and -8.5 <= x <= -1.0 and abs(y) <= 7.0:       # lit roof sign
        if 21.6 < z <= 23.6 and int((y + 20) // 2) % 2 == 0:
            return "signink"
        return "sign"
    m = body(x, y, z)
    if m == "paint" and abs(y) > 13.4 and 7.0 < z <= 11.0 and -27 < x < 27:
        return "checkd" if (int((x + 40) // 3) + (1 if z > 9.0 else 0)) % 2 == 0 else "checkw"
    return m

def police_body(x, y, z):
    if 20 < z <= 23.5 and -7.0 <= x <= -2.0 and abs(y) <= 10.5:    # light bar
        if abs(y) < 2.0:
            return "chrome"
        return "barred" if y < 0 else "barblue"
    m = body(x, y, z)
    if m == "paint":
        if z > 18.6:
            return "white"                          # white roof
        if abs(y) > 11.5 and -9.0 < x < 10.0 and z <= 18.6:
            if z <= 12.5 and abs(y) > 13.4:         # white doors with a gold shield
                if (x - 4.5) ** 2 + (z - 8.8) ** 2 <= 5.0:
                    return "badge"
                return "white"
    if m == "seam" and abs(y) > 13.4 and -9.0 < x < 10.5:
        return "whiteseam"
    return m

# ---- body kits for the sedan: each is rendered together with the car so the body hides what is behind it --------

def kit_bull_bar(x, y, z):
    if 29.0 <= x <= 33.0 and abs(y) <= 13.5:
        if x >= 30.5 and (6.0 < z <= 7.6 or 11.6 < z <= 13.2):
            return "k_bar"
        if x >= 30.5 and 6.0 < z <= 13.2 and (4.0 <= abs(y) <= 5.8 or 11.8 <= abs(y) <= 13.5):
            return "k_bar"
        if x < 30.5 and 6.0 < z <= 7.6 and 4.0 <= abs(y) <= 5.8:
            return "k_dark"
    return None

def kit_spoiler(x, y, z):
    if -28.0 <= x <= -24.5 and 7.5 <= abs(y) <= 9.8 and 12 < z <= 18:
        return "k_dark"
    if -31.5 <= x <= -23.5:
        if 17.2 < z <= 21.5 and 13.4 <= abs(y) <= 15.6:
            return "k_dark"
        if 18 < z <= 20 and abs(y) < 13.4:
            return "k_lip" if x < -29.6 else "k_wing"
    return None

def kit_roof_rack(x, y, z):
    if 20 < z <= 22.2 and -13.0 <= x <= 5.0 and abs(y) <= 10.4:
        rail = abs(y) > 8.8 or x < -11.4 or x > 3.4
        feet = z <= 21.0 and abs(y) > 8.8
        if feet or (z > 21.0 and (rail or abs(x + 4.0) < 0.8)):
            return "k_dark"
    for cy in (-4.6, 2.0):                            # two red fuel cans
        if -10.5 <= x <= -4.0 and abs(y - cy) <= 2.6 and 21.5 < z <= 27.0:
            return "k_chrome" if z > 25.8 and abs(x + 7.0) < 1.6 else ("k_candark" if abs(z - 23.8) < 0.7 else "k_can")
    if -1.6 <= x <= 3.2 and abs(y) <= 7.6:            # a rolled green tarp with two straps
        if (x - 0.8) ** 2 + (z - 23.6) ** 2 <= 6.4:
            return "k_strap" if abs(abs(y) - 4.0) < 0.8 else "k_tarp"
    return None

def kit_stripes(x, y, z):
    if not 1.8 <= abs(y) <= 5.4:
        return None
    return "k_stripe" if body(x, y, z) == "paint" else None

KITS = {"bull_bar": (kit_bull_bar, 21), "spoiler": (kit_spoiler, 23), "roof_rack": (kit_roof_rack, 28), "stripes": (kit_stripes, 21)}

def kit_frame(i, name):
    """only the kit's own pixels, as seen on the whole car"""
    fn, zmax = KITS[name]
    a = i * math.tau / DIRS
    full = cast(a, [fn, body, wheel], zmax)
    img = Image.new("RGBA", (FW, FH))
    mine = {k: g for k, g in full.items() if g[0].startswith("k_")}
    for k, (m, s) in mine.items():
        img.putpixel(k, colour(m, s, *k))
    if name != "stripes":                              # dark edge where it meets the air or the paint under it
        for (x, y) in mine:
            for k in ((x, y + 1), (x + 1, y), (x - 1, y), (x, y - 1)):
                if k in mine or not (0 <= k[0] < FW and 0 <= k[1] < FH):
                    continue
                if k not in full or k[1] >= y:
                    img.putpixel(k, OUT)
    return img

def render_kit(name):
    global FH, CY
    FH, CY = TALL                                      # the wing and rack stand above the sedan's own frame
    sheet = Image.new("RGBA", (FW * COLS, FH * (DIRS // COLS)))
    for i in range(DIRS):
        sheet.paste(kit_frame(i, name), ((i % COLS) * FW, (i // COLS) * FH))
    sheet.save(os.path.join(SPR, "car_kit_%s.png" % name))
    print("wrote car_kit_%s.png" % name)

# name: (body fn, wheel fn, shadow half length, highest voxel)
STYLES = {
    "pickup": (pickup_body, wheels_at(19.0), 32, 24),
    "van": (van_body, wheels_at(19.0), 32, 29),
    "taxi": (taxi_body, wheel, 30, 26),
    "police": (police_body, wheel, 30, 25),
}
# roof furniture and cargo get a dark contact line where they meet whatever is under them
PROPS = ({"crate", "crated"}, {"sack", "sackd"}, {"can"}, {"sign", "signink"}, {"barred", "barblue"})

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
    "liner": [(92, 88, 98), (76, 72, 84), (56, 52, 64)],
    "linerd": [(70, 66, 78), (60, 56, 68), (44, 42, 52)],
    "crate": [(214, 164, 96), (184, 132, 74), (134, 92, 54)],
    "crated": [(146, 100, 56), (124, 84, 48), (92, 62, 40)],
    "sack": [(222, 200, 154), (192, 168, 124), (142, 120, 90)],
    "sackd": [(150, 104, 66), (128, 88, 56), (96, 66, 44)],
    "can": [(222, 82, 60), (190, 56, 44), (136, 38, 36)],
    "rib": [(196, 196, 200), (180, 180, 186), (136, 136, 146)],
    "stripe": [(248, 164, 66), (230, 130, 44), (176, 94, 38)],
    "parcel": [(210, 164, 104), (186, 138, 84), (140, 102, 64)],
    "twine": [(112, 74, 46), (100, 66, 42), (76, 50, 34)],
    "sign": [(255, 252, 226), (255, 238, 170), (222, 190, 110)],
    "signink": [(52, 44, 40), (44, 36, 34), (34, 28, 28)],
    "checkd": [(48, 42, 48), (36, 32, 40), (26, 24, 32)],
    "checkw": [(246, 244, 232), (232, 228, 214), (174, 170, 168)],
    "white": [(244, 246, 250), (218, 222, 232), (160, 166, 184)],
    "whiteseam": [(140, 146, 164), (122, 128, 148), (96, 100, 120)],
    "badge": [(255, 220, 92), (240, 190, 56), (184, 138, 40)],
    "barred": [(255, 128, 104), (236, 52, 48), (164, 30, 40)],
    "barblue": [(128, 190, 255), (52, 116, 238), (32, 70, 170)],
    "k_bar": [(232, 236, 244), (176, 182, 196), (112, 118, 134)],
    "k_dark": [(96, 92, 104), (70, 66, 78), (48, 44, 56)],
    "k_wing": [(74, 70, 84), (54, 50, 64), (38, 34, 46)],
    "k_lip": [(250, 196, 62), (226, 164, 40), (172, 118, 32)],
    "k_can": [(232, 90, 62), (192, 58, 42), (136, 38, 34)],
    "k_candark": [(168, 50, 38), (140, 40, 34), (104, 30, 30)],
    "k_chrome": [(214, 216, 222), (178, 180, 190), (126, 128, 140)],
    "k_tarp": [(138, 168, 92), (106, 136, 70), (74, 98, 54)],
    "k_strap": [(214, 176, 112), (178, 140, 84), (132, 100, 62)],
    "k_stripe": [(255, 252, 238), (234, 228, 208), (178, 172, 164)],
}

def cast(angle, parts, zmax=21, zmap=None):
    """returns {(sx,sy): (material, shade)}: shade 0 top, 1 lit side, 2 shaded side. zmap (if given) gets the
    model height visible at each pixel, for the panel shading."""
    ca, sa = math.cos(angle), math.sin(angle)
    W, H = FW * SS, FH * SS
    buf = {}
    for layer in range(0, zmax * SS + 1):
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
                if zmap is not None:
                    zmap[(px // SS, py // SS)] = max(z, zmap.get((px // SS, py // SS), 0.0))
    out = {}
    for y in range(FH):
        for x in range(FW):
            got = [buf[k] for k in ((x * SS + i, y * SS + j) for i in range(SS) for j in range(SS)) if k in buf]
            if len(got) >= 2:
                out[(x, y)] = max(set(got), key=lambda g: (got.count(g), g[0] != "paint", g))
    return out

def colour(mat, shade, x, y):
    c = COL[mat][shade]
    return (c[0], c[1], c[2], 255)

def panes(sprung):
    """connected groups of glass pixels (windscreen, each side window, rear window)"""
    left = {k for k, (m, s) in sprung.items() if m == "glass"}
    out = []
    while left:
        stack = [left.pop()]
        group = []
        while stack:
            x, y = stack.pop()
            group.append((x, y))
            for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if n in left:
                    left.remove(n)
                    stack.append(n)
        out.append(group)
    return out

def shade_glass(trim, sprung):
    """each pane: sky light at the top falling to deep blue, one slanted glint, a shadow under the roof lip"""
    ramp = [(178, 224, 240), (138, 196, 222), (104, 164, 196), (76, 128, 168), (60, 100, 142)]
    for group in panes(sprung):
        x0, y0 = min(p[0] for p in group), min(p[1] for p in group)
        x1, y1 = max(p[0] for p in group), max(p[1] for p in group)
        h = max(1, y1 - y0)
        mid = (x1 - x0) * 0.45 + (y1 - y0) * 0.45
        for x, y in group:
            c = ramp[min(4, int((y - y0) / h * 4.0 + (x - x0) / max(1, x1 - x0) * 0.9))]
            d = (x - x0) + (y - y0) - mid
            if len(group) >= 8 and -1.5 <= d < 0.5:
                c = (232, 250, 255)
            elif len(group) >= 30 and 2.5 <= d < 3.5:
                c = (190, 232, 246)
            trim.putpixel((x, y), (c[0], c[1], c[2], 255))

def shade_paint(paint, trim, sprung, zmap, angle):
    """the tinted panels: a light falloff across the top, a lit shoulder where the top turns into the side, a dark
    rocker under it, door seams with a lit edge, and a sun glint on the roof."""
    ca, sa = math.cos(angle), math.sin(angle)
    tops = [k for k, (m, s) in sprung.items() if m == "paint" and s == 0]
    zroof = max((zmap.get(k, 0.0) for k in tops), default=0.0)
    roof = [k for k in tops if zmap.get(k, 0.0) >= zroof - 1.0]
    rx = sum(k[0] for k in roof) / max(1, len(roof))
    ry = sum(k[1] for k in roof) / max(1, len(roof))
    for (x, y), (m, s) in sprung.items():
        if m != "paint":
            continue
        above, below = sprung.get((x, y - 1)), sprung.get((x, y + 1))
        if s == 0:
            d = (x - CX) * 0.55 + (y - (CY - 13)) * 0.85        # distance from the top-left light
            v = 250 if d < -11 else 236 if d < -3 else 222 if d < 6 else 206
            if (x, y) in roof:
                e = (x - rx) + (y - ry)
                v = 236 if e < 0 else 218
                if any(sprung.get(n, ("", 0))[0] != "paint" or zmap.get(n, 0.0) < zroof - 1.0 for n in ((x, y + 1), (x + 1, y))):
                    v = 190                                      # the roof's trailing edge falls away
            elif below and below[0] == "paint" and below[1] != 0:
                v = 255                                          # shoulder line catches the sun
        else:
            v = 196 if s == 1 else 140
            if above and above[0] == "paint" and above[1] == 0:
                v += 22
            if not below or below[0] != "paint":
                v -= 40                                          # rocker / arch shadow
            elif sprung.get((x, y + 2), ("", 0))[0] != "paint":
                v -= 18
            z = zmap.get((x, y), 0.0)
            gx, gy = x + 0.5 - CX, y + 0.5 + z * 0.85 - CY
            mx, my = gx * ca + gy * sa, -gx * sa + gy * ca
            if abs(my) > 11.5 and 5.0 < z < 14.0 and s:
                if abs(mx + 2.0) < 0.6 or abs(mx - 10.0) < 0.6:
                    v = 92                                       # door seam
                elif abs(mx + 0.8) < 0.6 or abs(mx - 11.2) < 0.6:
                    v = min(255, v + 34)
        b = min(255, v + 5) if v < 170 else v
        paint.putpixel((x, y), (v, v, b, 255))
    def bare(x, y):                                              # no rib, sign or seam to cross
        return all(trim.getpixel((x + dx, y + dy))[3] == 0 for dx in (-1, 0, 1) for dy in (-1, 0, 1))
    glint = [(x, y) for x, y in roof if -6.0 <= (x - rx) + (y - ry) < -4.0 and abs(x - rx) < 7 and bare(x, y)]
    spark = (int(rx - 3), int(ry - 3))
    bright = spark in roof and bare(*spark)
    for x, y in glint:                                           # sun glint (untinted, so it reads on any paint)
        trim.putpixel((x, y), (255, 255, 255, 120))
    if bright:
        trim.putpixel(spark, (255, 255, 255, 235))

def outline(img, mask):
    for y in range(FH):
        for x in range(FW):
            if (x, y) in mask:
                continue
            if any((x + dx, y + dy) in mask for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                img.putpixel((x, y), OUT)

def shadow(angle, half=30):
    ca, sa = math.cos(angle), math.sin(angle)
    im = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    for y in range(FH):
        for x in range(FW):
            gx, gy = x + 0.5 - CX - 2, y + 0.5 - CY - 2
            mx, my = gx * ca + gy * sa, -gx * sa + gy * ca
            if rbox(mx, my, -half, half, 17, 9):
                im.putpixel((x, y), (10, 14, 18, 92))
    return im.filter(ImageFilter.GaussianBlur(1.0))

def frames(i, style="sedan"):
    body_fn, wheel_fn, half, zmax = STYLES.get(style, (body, wheel, 30, 21))
    a = i * math.tau / DIRS
    zmap = {}
    full = cast(a, [body_fn, wheel_fn], zmax, zmap)
    wh = cast(a, [wheel_fn], zmax)
    wheels, paint, trim = shadow(a, half), Image.new("RGBA", (FW, FH)), Image.new("RGBA", (FW, FH))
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
    shade_glass(trim, sprung)
    shade_paint(paint, trim, sprung, zmap, a)
    outline(trim, sprung)
    for group in PROPS:
        for (x, y), (m, s) in sprung.items():
            if m not in group:
                continue
            for k in ((x, y + 1), (x + 1, y), (x - 1, y)):
                under = sprung.get(k)
                if under and under[0] not in group:
                    trim.putpixel(k, OUT)
    return wheels, paint, trim

def render(style):
    global FH, CY
    FH, CY = FRAMES.get(style, TALL)
    sheets = [Image.new("RGBA", (FW * COLS, FH * (DIRS // COLS))) for _ in range(3)]
    for i in range(DIRS):
        for sheet, f in zip(sheets, frames(i, style)):
            sheet.paste(f, ((i % COLS) * FW, (i // COLS) * FH))
    prefix = "car" if style == "sedan" else "car_" + style
    for sheet, layer in zip(sheets, ("wheels", "paint", "trim")):
        sheet.save(os.path.join(SPR, "%s_%s.png" % (prefix, layer)))
        print("wrote", "%s_%s.png" % (prefix, layer))

def main():
    for name in sys.argv[1:] or ["sedan"] + list(STYLES) + ["kit_" + k for k in KITS]:
        if name.startswith("kit_"):
            render_kit(name[4:])
        else:
            render(name)

if __name__ == "__main__":
    main()
