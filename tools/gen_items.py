#!/usr/bin/env python3
"""Item icon strip (original, CC0): 16x16 icons in data/items.json key order. Deterministic."""
import os, json, math
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = (42, 26, 16, 255)
S = 16

def C(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)

class Ic:
    def __init__(self):
        self.p = {}
    def px(self, x, y, c):
        if 0 <= x < S and 0 <= y < S:
            self.p[(x, y)] = C(c) if isinstance(c, str) else c
    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.px(x, y, c)
    def ell(self, cx, cy, rx, ry, c):
        for y in range(S):
            for x in range(S):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1:
                    self.px(x, y, c)
    def line(self, x0, y0, x1, y1, c):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1):
            self.px(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c)
    def image(self, glow=None):
        im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        out = set()
        for (x, y) in self.p:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                q = (x + dx, y + dy)
                if q not in self.p and 0 <= q[0] < S and 0 <= q[1] < S:
                    out.add(q)
        if glow:
            for (x, y) in list(out):
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    q = (x + dx, y + dy)
                    if q not in self.p and q not in out and 0 <= q[0] < S and 0 <= q[1] < S:
                        im.putpixel(q, glow)
        for q in out:
            im.putpixel(q, OUT)
        for q, c in self.p.items():
            im.putpixel(q, c)
        return im

def fish(body, belly, fin, stripe=None, spot=None, big=False):
    i = Ic()
    h = 4 if big else 3
    i.ell(7, 8, 6, h, body)
    i.ell(7, 9, 5, h - 1, belly) if False else None
    for x in range(3, 11):
        i.px(x, 8 + h - 1, belly)
        i.px(x, 8 + h - 2, belly)
    # tail
    i.px(12, 8, fin); i.px(13, 6, fin); i.px(13, 7, fin); i.px(13, 8, fin); i.px(13, 9, fin); i.px(13, 10, fin); i.px(14, 5, fin); i.px(14, 11, fin)
    i.px(12, 7, body); i.px(12, 9, body)
    # dorsal fin
    i.px(6, 8 - h - 1, fin); i.px(7, 8 - h - 1, fin); i.px(8, 8 - h - 1, fin)
    # eye
    i.px(3, 7, "#ffffff"); i.px(3, 7 if False else 7, "#ffffff"); i.px(2, 7, body)
    i.px(3, 7, "#fff8e8"); i.px(3, 8, "#2a1a10")
    if stripe:
        for x in (6, 8, 10):
            for y in range(8 - h + 1, 8 + 1):
                i.px(x, y, stripe)
    if spot:
        for (x, y) in spot:
            i.px(x, y, spot[(x, y)] if isinstance(spot, dict) else "#ffffff")
    # highlight
    i.px(5, 8 - h + 1, "#ffffff")
    i.px(4, 8 - h + 2, body if False else "#ffffff")
    return i

icons = {}

def wood():
    i = Ic()
    i.rect(2, 5, 13, 11, "#8a5a34")
    i.rect(2, 5, 13, 6, "#a8743f")
    i.rect(2, 10, 13, 11, "#6a4026")
    for x in (5, 8, 11):
        i.px(x, 8, "#6a4026")
    i.rect(1, 6, 3, 10, "#d8a868")  # cut end
    i.px(2, 8, "#8a5a34"); i.px(1, 7, "#fff0c0")
    i.px(3, 7, "#8a5a34")
    return i
icons['wood'] = wood

def stone():
    i = Ic()
    i.ell(8, 9, 6, 4.2, "#8c8c94")
    i.rect(4, 11, 12, 12, "#6a6a74")
    i.ell(7, 7, 3.2, 1.8, "#a8a8b2")
    i.px(6, 6, "#f4f4f8"); i.px(7, 6, "#f4f4f8"); i.px(5, 7, "#d8d8e0")
    i.px(11, 9, "#6a6a74"); i.px(10, 10, "#6a6a74")
    return i
icons['stone'] = stone

def turnip_seed():
    i = Ic()
    i.rect(3, 2, 12, 14, "#e8d4a0")
    i.rect(3, 2, 12, 4, "#b8456a")  # top band
    i.rect(3, 13, 12, 14, "#c8b480")
    i.rect(4, 3, 5, 3, "#d86a8a")
    # turnip pic
    i.ell(8, 9, 2.6, 2.4, "#f4f0f4")
    i.rect(6, 10, 10, 10, "#c070b0")
    i.px(8, 6, "#4a9a3a"); i.px(7, 5, "#5ab04a"); i.px(9, 5, "#5ab04a")
    i.px(7, 8, "#ffffff")
    return i
icons['turnip_seed'] = turnip_seed

def turnip():
    i = Ic()
    i.ell(8, 10, 5, 4, "#f2eaf2")
    i.rect(4, 11, 12, 12, "#c070b0")
    i.rect(6, 12, 10, 13, "#a8509a")
    i.rect(5, 9, 11, 10, "#d890c8")
    i.px(8, 14, "#d8c8b0")
    for (x, y) in ((8, 6), (7, 5), (6, 3), (9, 5), (10, 3), (8, 4), (8, 3), (8, 2)):
        i.px(x, y, "#4a9a3a")
    i.px(6, 4, "#5ab04a"); i.px(10, 4, "#5ab04a")
    i.px(5, 8, "#ffffff"); i.px(6, 7, "#ffffff"); i.px(6, 8, "#ffffff")
    return i
icons['turnip'] = turnip

def egg():
    i = Ic()
    i.ell(8, 9, 4, 5, "#f4e4c4")
    i.ell(8, 6, 3, 3, "#f4e4c4")
    i.rect(10, 10, 12, 12, "#d8bf94")
    i.px(9, 13, "#d8bf94"); i.px(8, 13, "#d8bf94")
    i.px(6, 5, "#ffffff"); i.px(6, 6, "#ffffff"); i.px(7, 4, "#ffffff")
    i.px(9, 9, "#d8bf94")
    return i
icons['egg'] = egg

def milk():
    i = Ic()
    i.rect(6, 1, 9, 2, "#c84a4a")  # cap
    i.rect(6, 3, 9, 4, "#e8f0f4")  # neck
    i.rect(4, 5, 11, 14, "#e8f0f4")
    i.rect(4, 8, 11, 12, "#ffffff")
    i.rect(5, 9, 10, 11, "#c84a4a") if False else None
    i.rect(5, 9, 10, 11, "#6aa8d8")  # label
    i.px(7, 10, "#ffffff"); i.px(8, 10, "#ffffff")
    i.rect(10, 5, 11, 14, "#c0d0d8")
    i.px(5, 6, "#ffffff"); i.px(5, 7, "#ffffff")
    i.rect(4, 13, 11, 14, "#c0d0d8")
    return i
icons['milk'] = milk
def goat_milk():
    i = Ic()
    i.rect(6, 1, 9, 2, "#6a8a3a")  # green cap
    i.rect(6, 3, 9, 4, "#f4ecd8")  # neck
    i.rect(4, 5, 11, 14, "#f4ecd8")
    i.rect(4, 8, 11, 12, "#fffaf0")
    i.rect(5, 9, 10, 11, "#b89a5a")  # label
    i.px(7, 10, "#fffaf0"); i.px(8, 10, "#fffaf0")   # a little goat head mark
    i.px(6, 9, "#7a5a2a"); i.px(9, 9, "#7a5a2a")
    i.rect(10, 5, 11, 14, "#d8ccb0")
    i.px(5, 6, "#fffaf0"); i.px(5, 7, "#fffaf0")
    i.rect(4, 13, 11, 14, "#d8ccb0")
    return i
icons['goat_milk'] = goat_milk

def fish_small():
    i = Ic()
    i.ell(7, 8, 4.5, 2.3, "#9ab8c8")
    for x in range(4, 10):
        i.px(x, 9, "#e0eef4")
    i.px(11, 7, "#7a98a8"); i.px(11, 8, "#7a98a8"); i.px(11, 9, "#7a98a8")
    i.px(12, 6, "#7a98a8"); i.px(12, 7, "#7a98a8"); i.px(12, 9, "#7a98a8"); i.px(12, 10, "#7a98a8")
    i.px(4, 7, "#ffffff"); i.px(4, 8, "#2a1a10")
    i.px(6, 7, "#d0e4ee"); i.px(7, 7, "#d0e4ee")
    return i
icons['minnow'] = fish_small

def perch():
    i = fish("#6a9a48", "#e8e090", "#d86a38", stripe="#3a6a2a")
    i.px(7, 4, "#d86a38"); i.px(9, 4, "#d86a38")
    return i
icons['perch'] = perch

def carp():
    i = fish("#c89a48", "#f0d890", "#a8742c", big=True)
    for (x, y) in ((6, 7), (8, 6), (7, 9), (9, 8), (10, 7), (5, 9)):
        i.px(x, y, "#e8c070")
    i.px(1, 9, "#f0d890"); i.px(2, 10, "#a8742c")  # barbel
    return i
icons['carp'] = carp

def pike():
    i = Ic()
    i.ell(7, 8, 6.5, 2.6, "#4a7a58")
    for x in range(2, 12):
        i.px(x, 9, "#d8e0a8")
    i.rect(0, 8, 2, 9, "#4a7a58")  # long snout
    i.px(0, 9, "#d8e0a8")
    for x in (5, 7, 9):
        i.px(x, 7, "#b8d088")
    i.px(10, 5, "#386048"); i.px(11, 5, "#386048"); i.px(11, 6, "#386048")
    i.px(12, 7, "#4a7a58"); i.px(12, 8, "#4a7a58"); i.px(12, 9, "#4a7a58")
    i.px(13, 6, "#386048"); i.px(13, 7, "#386048"); i.px(13, 9, "#386048"); i.px(13, 10, "#386048"); i.px(13, 8, "#386048")
    i.px(3, 7, "#ffe070"); i.px(3, 8, "#2a1a10") if False else None
    i.px(4, 7, "#fff0a0")
    i.px(5, 6, "#a8d0a0")
    i.px(8, 10, "#386048")
    return i
icons['pike'] = pike

def frost_char():
    """Arctic char: slim, blue-grey back with pale spots, orange-red belly, white-edged lower fins, frost sparkle."""
    i = Ic()
    back, flank, belly, fin = "#3e5a74", "#5a7890", "#e8582c", "#c84028"
    i.ell(7, 8, 6, 2.5, flank)
    for x in range(2, 12):
        i.px(x, 6, back)
    for x in range(3, 11):
        i.px(x, 9, belly)
    for x in range(4, 10):
        i.px(x, 10, "#f07848")
    for (x, y) in ((5, 7), (7, 6), (8, 8), (10, 7), (6, 8)):
        i.px(x, y, "#c8dce8")  # pale spots
    i.px(7, 5, back); i.px(8, 5, back)  # dorsal
    # lower fins: orange with a white leading edge
    i.px(5, 11, "#ffffff"); i.px(6, 11, fin)
    i.px(9, 11, "#ffffff"); i.px(10, 11, fin)
    # forked tail
    i.px(12, 7, flank); i.px(12, 8, flank); i.px(12, 9, flank)
    for y in range(6, 11):
        i.px(13, y, back)
    i.px(14, 5, back); i.px(14, 11, back)
    i.px(3, 7, "#fff8e8"); i.px(3, 8, "#2a1a10")  # eye
    # frost sparkle (kept clear of the body outline)
    for (x, y) in ((1, 2), (3, 2), (2, 1)):
        i.px(x, y, "#c8ecff")
    i.px(2, 2, "#ffffff")
    return i
icons['frost_char'] = frost_char

def burbot():
    """Burbot: long eel-like mottled olive-brown body, pale belly, chin barbel, long low dorsal/anal fins to a rounded tail."""
    i = Ic()
    body, dark, belly, fin = "#7a6c3c", "#4e4426", "#e0d4a0", "#9a8a52"
    i.ell(7.5, 8, 6.5, 1.8, body)
    i.ell(4, 8, 3, 2.3, body)  # broad flat head
    for x in range(3, 12):
        i.px(x, 9, belly)
    for x in range(3, 7):
        i.px(x, 10, belly)
    for (x, y) in ((5, 7), (7, 8), (8, 7), (10, 7), (11, 8), (4, 6), (9, 8), (12, 7)):
        i.px(x, y, dark)  # mottling
    # long low dorsal and anal fins running into the tail
    for x in range(7, 13):
        i.px(x, 6, fin)
    for x in range(8, 13):
        i.px(x, 10, fin)
    # rounded tail
    for y in range(6, 11):
        i.px(13, y, fin)
    for y in range(7, 10):
        i.px(14, y, fin)
    i.px(2, 7, "#fff0a0"); i.px(3, 7, "#2a1a10")  # eye
    i.px(2, 11, "#d8c890")  # chin barbel
    i.px(3, 6, "#a89a60")  # highlight
    return i
icons['burbot'] = burbot

def glacier_pike():
    """Glacier Pike (legendary winter fish): long torpedo body, steel-blue back, pale ice-silver flank with faint bars, duck-bill snout, forked tail, frost sparkles."""
    i = Ic()
    back, flank, belly, bar, fin = "#3a5e86", "#9cc8e4", "#e8f6ff", "#d4ecfa", "#5a86ae"
    i.ell(7.5, 8, 5.5, 2.4, flank)
    for x in range(3, 12):
        i.px(x, 6, back)
    for x in range(4, 11):
        i.px(x, 7, "#6e9cc4")
    for x in range(3, 12):
        i.px(x, 10, belly)
    for x in range(4, 11):
        i.px(x, 9, "#c4e2f4")
    for x in (5, 7, 9, 11):  # faint pale bars
        i.px(x, 8, bar); i.px(x, 9, belly)
    # duck-bill snout
    i.rect(0, 8, 2, 9, flank)
    i.px(0, 8, back); i.px(1, 8, back); i.px(0, 9, "#c4e2f4")
    # dorsal fin set far back like a pike
    i.px(9, 5, fin); i.px(10, 5, fin); i.px(10, 4, back)
    i.px(9, 11, fin); i.px(10, 11, fin)  # anal fin
    # forked tail
    i.px(13, 7, flank); i.px(13, 8, flank); i.px(13, 9, flank)
    i.px(14, 6, fin); i.px(14, 7, fin); i.px(14, 9, fin); i.px(14, 10, fin)
    i.px(15, 5, back); i.px(15, 11, back)
    i.px(3, 7, "#ffffff"); i.px(4, 7, "#1a2a3a")  # eye
    i.px(6, 7, "#ffffff")  # highlight
    # frost crystals, clear of the body outline
    for (x, y) in ((2, 2), (1, 3), (3, 3), (2, 4)):
        i.px(x, y, "#c8ecff")
    i.px(2, 3, "#ffffff")
    i.px(13, 2, "#c8ecff")
    return i
icons['glacier_pike'] = glacier_pike

def koi():
    i = fish("#f4a028", "#fff4d8", "#ffd860", big=True)
    for (x, y) in ((6, 6), (7, 6), (8, 6), (9, 7), (8, 9)):
        i.px(x, y, "#fff8f0")
    i.px(6, 5, "#e84a28"); i.px(7, 5, "#e84a28")
    i.px(9, 6, "#e84a28")
    # sparkle
    for (x, y) in ((1, 2), (0, 2), (2, 2), (1, 1), (1, 3)):
        i.px(x, y, "#fff4a0")
    i.px(14, 13, "#fff4a0"); i.px(13, 13, "#ffd860"); i.px(15, 13, "#ffd860")
    return i
icons['golden_koi'] = koi

def sardine():
    i = Ic()
    i.ell(7, 8, 5.5, 2.4, "#8aa8c8")
    for x in range(3, 11):
        i.px(x, 9, "#e4eef8")
    for x in range(3, 11):
        i.px(x, 7, "#5a7aa8")  # dark back
    i.px(12, 8, "#6a88b0"); i.px(12, 7, "#6a88b0"); i.px(12, 9, "#6a88b0")
    i.px(13, 6, "#6a88b0"); i.px(13, 7, "#6a88b0"); i.px(13, 9, "#6a88b0"); i.px(13, 10, "#6a88b0")
    i.px(3, 8, "#ffffff"); i.px(3, 7, "#2a1a10")
    i.px(6, 8, "#d8e8f4"); i.px(8, 8, "#d8e8f4")  # scale glints
    i.px(7, 5, "#6a88b0")
    return i
icons['sardine'] = sardine

def mackerel():
    i = fish("#3a9a8a", "#d8ecd8", "#2a6a6a", stripe="#1a4a5a")
    i.px(5, 8 - 3 - 1, "#2a6a6a")  # second dorsal
    for x in (4, 5, 6, 7, 8, 9, 10):
        i.px(x, 6, "#5ac0a8") if x % 2 else None
    return i
icons['mackerel'] = mackerel

def tuna():
    i = fish("#2a3e78", "#e4ecf4", "#1e2c58", big=True)
    for (x, y) in ((8, 12), (9, 12), (10, 12)):
        i.px(x, y, "#f4d83a")  # yellow finlets along belly
    for (x, y) in ((11, 6), (11, 10), (10, 5)):
        i.px(x, y, "#f4d83a")
    i.px(5, 6, "#5a74b8"); i.px(6, 5, "#4a64a8"); i.px(7, 6, "#4a64a8")  # sheen
    i.px(14, 8, "#1e2c58")
    return i
icons['tuna'] = tuna

def swordfish():
    i = Ic()
    i.ell(8, 8, 5.5, 3.4, "#5a7a98")
    for x in range(5, 12):
        i.px(x, 10, "#c8d8e4"); i.px(x, 11, "#c8d8e4") if x < 11 else None
    i.line(0, 7, 4, 8, "#c0ccd8")  # long bill
    i.px(1, 7, "#a0b0c0"); i.px(0, 6, "#c0ccd8")
    i.px(12, 7, "#5a7a98"); i.px(12, 8, "#5a7a98"); i.px(12, 9, "#5a7a98")
    i.px(13, 5, "#3a5870"); i.px(13, 6, "#3a5870"); i.px(13, 7, "#3a5870"); i.px(13, 9, "#3a5870"); i.px(13, 10, "#3a5870"); i.px(13, 11, "#3a5870")
    i.px(14, 4, "#3a5870"); i.px(14, 12, "#3a5870")
    for x in (6, 7, 8, 9):
        i.px(x, 4, "#3a5870")  # tall dorsal
    i.px(7, 3, "#3a5870"); i.px(8, 3, "#3a5870")
    i.px(5, 7, "#ffffff"); i.px(5, 8, "#2a1a10")
    i.px(7, 6, "#8aa8c0"); i.px(8, 6, "#8aa8c0"); i.px(6, 5, "#8aa8c0")
    return i
icons['swordfish'] = swordfish

def smuggle_crate():
    i = Ic()
    i.rect(2, 4, 13, 13, "#8a5a34")
    i.rect(2, 4, 13, 5, "#a8743f")
    i.rect(2, 12, 13, 13, "#6a4026")
    i.rect(2, 8, 13, 8, "#6a4026")  # plank gap
    i.rect(11, 5, 13, 12, "#7a4e2c")
    i.rect(5, 4, 6, 13, "#c43a3a")  # red stripe
    i.px(5, 5, "#e46a5a")
    for (x, y) in ((3, 6), (9, 10), (10, 6)):
        i.rect(x, y, x + 1, y + 1, "#2a1e18")  # tarry seals
    i.px(3, 10, "#2a1e18"); i.px(4, 10, "#2a1e18")
    return i
icons['smuggle_crate'] = smuggle_crate

def worm():
    i = Ic()
    pts = [(3, 11), (4, 10), (5, 10), (6, 11), (7, 12), (8, 11), (9, 10), (10, 9), (11, 8), (12, 9)]
    for k, (x, y) in enumerate(pts):
        i.rect(x, y, x, y + 1, "#d87a8a" if k % 2 == 0 else "#b85a6a")
    for k, (x, y) in enumerate(pts):
        i.px(x, y, "#f0a0aa" if k % 2 == 0 else "#d87a8a")
    i.px(12, 9, "#f0a0aa"); i.px(13, 8, "#f0a0aa") if False else None
    i.px(12, 10, "#b85a6a")
    i.px(11, 9, "#fff0f0") if False else None
    return i
icons['worm_bait'] = worm

def glow():
    i = Ic()
    i.ell(8, 8, 4, 4, "#60f0b0")
    i.ell(8, 8, 2.4, 2.4, "#d8ffe8")
    i.px(8, 8, "#ffffff"); i.px(7, 7, "#ffffff")
    i.px(8, 3, "#a8ffd8"); i.px(8, 13, "#a8ffd8"); i.px(3, 8, "#a8ffd8"); i.px(13, 8, "#a8ffd8")
    return i
icons['glow_bait'] = glow

def rod(c1, c2, tip, reel):
    i = Ic()
    i.line(2, 14, 12, 3, c1)
    i.line(3, 14, 13, 3, c2)
    i.px(12, 3, tip); i.px(13, 2, tip)
    i.rect(3, 11, 4, 12, "#6a4a30")  # grip
    i.px(5, 10, reel); i.px(6, 10, reel); i.px(5, 11, reel); i.px(6, 11, reel)
    i.line(13, 3, 14, 9, "#e8e8e8")  # line
    i.px(14, 10, "#c84a4a"); i.px(14, 11, "#ffffff")
    i.px(3, 12, "#8a6a48")
    return i
icons['rod_bamboo'] = lambda: rod("#c8a850", "#a88838", "#8a6a28", "#8c8c94")
def carbon():
    i = rod("#4a4a58", "#2e2e3a", "#2e2e3a", "#e0b040")
    i.px(8, 8, "#9aa0b8"); i.px(7, 9, "#9aa0b8"); i.px(10, 6, "#9aa0b8")
    return i
icons['rod_carbon'] = carbon

def wool():
    i = Ic()
    for (cx, cy, r) in ((6, 7, 3), (10, 7, 3), (8, 10, 3.4), (8, 6, 2.6)):
        i.ell(cx, cy, r, r, "#f4f0e4")
    for (x, y) in ((5, 11), (10, 12), (11, 10), (7, 12), (4, 9)):
        i.px(x, y, "#d8d0bc")
    i.px(5, 5, "#ffffff"); i.px(6, 5, "#ffffff"); i.px(4, 6, "#ffffff")
    i.px(8, 8, "#d8d0bc"); i.px(9, 9, "#d8d0bc")
    return i
icons['wool'] = wool

def saddle():
    i = Ic()
    i.rect(2, 6, 13, 10, "#a85a30")
    i.rect(2, 4, 5, 8, "#c0703c")  # pommel
    i.rect(11, 4, 13, 8, "#c0703c")  # cantle
    i.rect(5, 10, 10, 12, "#8a4424")
    i.rect(6, 12, 9, 13, "#6a3418") if False else None
    i.rect(3, 8, 12, 9, "#8a4424")
    i.rect(6, 6, 9, 7, "#d08a50")
    i.px(3, 5, "#f0b878"); i.px(4, 5, "#f0b878")
    i.px(7, 14, "#e0c050"); i.px(8, 14, "#e0c050"); i.px(7, 13, "#e0c050"); i.px(8, 13, "#e0c050")
    i.px(7, 12, "#8a4424")
    return i
icons['saddle'] = saddle

def fur():
    i = Ic()
    i.rect(4, 3, 11, 14, "#8a5a3a")
    i.rect(1, 4, 4, 10, "#8a5a3a")   # sleeves
    i.rect(11, 4, 14, 10, "#8a5a3a")
    i.rect(6, 2, 9, 3, "#f0e4cc")    # collar
    i.rect(5, 3, 10, 4, "#f0e4cc")
    i.rect(7, 5, 8, 14, "#6a4228")   # opening
    i.rect(4, 13, 11, 14, "#f0e4cc") # hem
    i.rect(1, 9, 4, 10, "#f0e4cc"); i.rect(11, 9, 14, 10, "#f0e4cc")
    for (x, y) in ((5, 7), (10, 8), (5, 11), (10, 11), (2, 6)):
        i.px(x, y, "#a8744c")
    i.px(6, 2, "#ffffff"); i.px(5, 3, "#ffffff")
    return i
icons['fur_coat'] = fur

def armour():
    i = Ic()
    i.rect(3, 2, 12, 11, "#9aa4b4")
    i.rect(2, 3, 13, 5, "#9aa4b4")
    i.rect(4, 11, 11, 13, "#9aa4b4")
    i.rect(6, 13, 9, 14, "#9aa4b4")
    i.rect(10, 3, 12, 12, "#6e7888")   # shade
    i.rect(7, 4, 8, 11, "#c0c8d4")     # ridge
    i.rect(5, 6, 10, 7, "#c0c8d4")
    i.rect(7, 4, 8, 11, "#d8a838") if False else None
    i.px(7, 6, "#d8a838"); i.px(8, 6, "#d8a838"); i.px(7, 7, "#d8a838"); i.px(8, 7, "#d8a838")
    i.px(4, 3, "#ffffff"); i.px(5, 3, "#ffffff"); i.px(3, 4, "#ffffff")
    i.rect(5, 2, 10, 2, "#6e7888")
    return i
icons['armour'] = armour

def hoe(metal, shade):
    i = Ic()
    i.line(3, 13, 11, 4, "#8a5a2c")      # handle
    i.line(4, 13, 12, 4, "#a87a40")
    i.rect(9, 2, 13, 3, metal)           # blade head
    i.rect(12, 3, 13, 6, metal)
    i.px(13, 6, shade); i.px(12, 6, shade); i.px(9, 3, shade)
    i.px(10, 2, "#ffffff")
    return i
icons['hoe_copper'] = lambda: hoe("#d4814a", "#a85a2a")
icons['hoe_iron'] = lambda: hoe("#b8c0cc", "#7a8494")

def can(body, shade):
    i = Ic()
    i.rect(3, 6, 10, 12, body)           # tank
    i.rect(3, 6, 4, 12, shade)
    i.rect(4, 5, 9, 5, shade)            # rim
    i.line(10, 8, 14, 5, body)           # spout
    i.line(10, 9, 14, 6, body)
    i.rect(14, 3, 14, 6, shade)          # rose
    i.line(4, 4, 9, 4, shade)            # handle arc
    i.px(4, 5, shade); i.px(9, 5, shade)
    i.px(5, 8, "#ffffff"); i.px(5, 9, "#ffffff")
    return i
icons['watering_can_copper'] = lambda: can("#d4814a", "#a85a2a")
icons['watering_can_iron'] = lambda: can("#b8c0cc", "#7a8494")

def fibre():
    i = Ic()
    for k, (x0, y0, x1, y1) in enumerate([(3, 13, 6, 3), (6, 14, 8, 2), (9, 13, 10, 4), (11, 13, 13, 6)]):
        i.line(x0, y0, x1, y1, "#6aa238" if k % 2 == 0 else "#8cc050")
    i.rect(4, 11, 11, 12, "#c8a050")   # twine
    i.px(5, 11, "#e8c878")
    return i
icons['fibre'] = fibre

def hay():
    i = Ic()
    i.ell(8, 10, 6, 4, "#c8a040")                 # bundle
    for x in range(3, 14, 2):                     # straws, lit on the left
        i.line(x, 6 + (x % 3), x + 1, 13, "#e8c860" if x < 8 else "#b08a30")
    i.rect(3, 9, 13, 10, "#8a6020")               # twine band
    i.px(4, 9, "#c08840")
    i.px(5, 6, "#fff0a0"); i.px(7, 5, "#fff0a0")
    return i
icons['hay'] = hay

def fertiliser():
    i = Ic()
    i.rect(4, 4, 11, 14, "#8a6a3a")              # sack
    i.rect(5, 5, 10, 13, "#b08850")
    i.rect(5, 5, 6, 13, "#c8a066")               # lit side
    i.rect(4, 3, 11, 4, "#6a4e28")               # tied top
    i.px(7, 2, "#6a4e28"); i.px(8, 2, "#6a4e28")
    i.ell(8, 10, 2, 2, "#5a9a30")                # green sprout mark
    i.px(8, 7, "#5a9a30"); i.px(9, 7, "#7ac040")
    return i
icons['fertiliser'] = fertiliser

def sprinkler():
    i = Ic()
    i.rect(7, 8, 8, 13, "#b8c0cc")      # pipe
    i.rect(6, 12, 9, 14, "#787c82")     # base
    i.rect(4, 5, 11, 7, "#d4814a")      # head
    i.rect(5, 4, 10, 4, "#eeaa6e")
    i.px(2, 4, "#96d2ff"); i.px(13, 4, "#96d2ff"); i.px(7, 1, "#96d2ff"); i.px(1, 6, "#96d2ff"); i.px(14, 6, "#96d2ff")
    return i
icons['sprinkler'] = sprinkler

def packet(band, band_l, pic):
    def f():
        i = Ic()
        i.rect(3, 2, 12, 14, "#e8d4a0")
        i.rect(3, 2, 12, 4, band)
        i.rect(3, 13, 12, 14, "#c8b480")
        i.rect(4, 3, 5, 3, band_l)
        pic(i)
        return i
    return f

def pic_potato(i):
    i.ell(8, 9, 3, 2.2, "#c89a58"); i.px(7, 8, "#e8c888"); i.px(9, 10, "#8a5a2c")
def pic_tomato(i):
    i.ell(8, 9, 2.8, 2.6, "#e04a3a"); i.px(7, 8, "#ff9a8a"); i.px(8, 6, "#4a9a3a"); i.px(7, 6, "#4a9a3a"); i.px(9, 6, "#4a9a3a")
def pic_pumpkin(i):
    i.ell(8, 9, 3.2, 2.6, "#f08a20"); i.px(8, 7, "#a85a10"); i.px(8, 6, "#4a9a3a"); i.px(6, 9, "#c86a10"); i.px(10, 9, "#c86a10")
def pic_strawberry(i):
    i.ell(8, 9, 2.6, 2.8, "#e0345a"); i.px(7, 8, "#ff8aa0"); i.px(8, 6, "#4a9a3a"); i.px(7, 6, "#4a9a3a"); i.px(9, 6, "#4a9a3a"); i.px(7, 10, "#ffe08a"); i.px(9, 9, "#ffe08a")
def pic_kale(i):
    i.ell(8, 9, 3.2, 2.8, "#3f9a52"); i.px(8, 7, "#7ad08a"); i.px(7, 9, "#2a7a3c"); i.px(9, 10, "#2a7a3c"); i.px(6, 8, "#7ad08a")
icons['strawberry_seed'] = packet("#b8244a", "#e0546e", pic_strawberry)
icons['kale_seed'] = packet("#2f7a42", "#5ab06a", pic_kale)
def pic_radish(i):
    i.ell(8, 9, 2.4, 2.8, "#d8406a"); i.px(8, 12, "#f4e8e8"); i.px(8, 6, "#4a9a3a"); i.px(7, 6, "#4a9a3a")
def pic_corn(i):
    i.rect(7, 6, 9, 12, "#e8c840"); i.px(6, 8, "#5ab04a"); i.px(10, 8, "#5ab04a"); i.px(8, 7, "#fff0a0")
icons['radish_seed'] = packet("#a82a50", "#d8546e", pic_radish)
icons['corn_seed'] = packet("#b8982a", "#e8c860", pic_corn)
icons['potato_seed'] = packet("#8a6a3a", "#b08a54", pic_potato)
icons['tomato_seed'] = packet("#b8342a", "#e05a4a", pic_tomato)
icons['pumpkin_seed'] = packet("#c86a10", "#f0922a", pic_pumpkin)

def potato():
    i = Ic()
    i.ell(8, 9, 5.5, 4, "#c89a58"); i.rect(4, 11, 12, 12, "#a87a40")
    i.px(6, 7, "#e8c888"); i.px(7, 7, "#e8c888"); i.px(10, 10, "#7a5028"); i.px(5, 10, "#7a5028"); i.px(9, 6, "#7a5028")
    return i
def tomato():
    i = Ic()
    i.ell(8, 9, 5, 4.5, "#e04a3a"); i.rect(4, 11, 12, 12, "#b8342a")
    i.px(6, 6, "#ffb0a0"); i.px(7, 6, "#ffb0a0"); i.px(6, 7, "#ffb0a0")
    for x, y in [(8, 4), (7, 4), (9, 4), (8, 3), (6, 5), (10, 5)]:
        i.px(x, y, "#4a9a3a")
    return i
def pumpkin():
    i = Ic()
    i.ell(8, 10, 6, 4.5, "#f08a20"); i.ell(5.5, 10, 2, 4.2, "#d66a12"); i.ell(10.5, 10, 2, 4.2, "#d66a12")
    i.rect(7, 5, 9, 6, "#5a8a2a"); i.px(9, 4, "#5a8a2a"); i.px(6, 8, "#ffc060"); i.px(7, 8, "#ffc060")
    return i
def strawberry():
    i = Ic()
    i.ell(8, 9, 4.2, 4.4, "#e0345a"); i.rect(5, 12, 11, 13, "#b8244a")
    i.px(6, 7, "#ff9ab0"); i.px(7, 7, "#ff9ab0")
    for x, y in [(6, 10), (9, 9), (8, 12), (10, 11), (7, 11)]:
        i.px(x, y, "#ffe08a")
    for x, y in [(8, 4), (7, 4), (9, 4), (6, 5), (10, 5), (8, 3)]:
        i.px(x, y, "#4a9a3a")
    return i
def kale():
    i = Ic()
    i.ell(8, 9, 5.5, 4.2, "#3f9a52"); i.ell(5.5, 9, 2, 3.6, "#2f7a42"); i.ell(10.5, 9, 2, 3.6, "#2f7a42")
    i.line(8, 5, 8, 13, "#a8e0b0")
    i.px(6, 7, "#7ad08a"); i.px(10, 7, "#7ad08a"); i.px(6, 10, "#7ad08a"); i.px(10, 10, "#7ad08a")
    return i
icons['strawberry'] = strawberry
icons['kale'] = kale
def radish():
    i = Ic()
    i.ell(8, 9, 3.8, 4.2, "#d8406a"); i.ell(8, 10, 2.4, 2.8, "#e8708a"); i.px(8, 14, "#f4e8e8"); i.px(8, 15, "#f4e8e8")
    for x, y in [(8, 4), (7, 3), (9, 3), (6, 4), (10, 4), (8, 2)]:
        i.px(x, y, "#4a9a3a")
    i.px(6, 8, "#ff9ab0")
    return i
def corn():
    i = Ic()
    i.ell(8, 8, 2.8, 5.6, "#e8c840"); i.ell(8, 8, 1.6, 4.4, "#f8e070")
    for y in (5, 7, 9, 11):
        i.px(7, y, "#c8a028"); i.px(9, y + 1, "#c8a028")
    i.line(3, 14, 7, 6, "#4a9a3a"); i.line(13, 14, 9, 6, "#3a8a2a")
    return i
icons['radish'] = radish
icons['corn'] = corn
icons['potato'] = potato
icons['tomato'] = tomato
icons['pumpkin'] = pumpkin

def dish(food, food_l, extra=None):
    def f():
        i = Ic()
        i.ell(8, 10, 7, 3.5, "#e8e8f0")      # plate
        i.ell(8, 9, 5.5, 2.6, "#c8ccd8")
        i.ell(8, 8, 4.5, 2.6, food)
        i.px(6, 7, food_l); i.px(7, 7, food_l); i.px(9, 8, food_l)
        if extra:
            extra(i)
        return i
    return f
icons['baked_potato'] = dish("#c89a58", "#f0d898", lambda i: (i.px(8, 6, "#fff4a0"), i.px(7, 6, "#fff4a0")))
icons['fried_egg'] = dish("#f6f2e4", "#ffffff", lambda i: (i.ell(8, 8, 1.6, 1.4, "#f8c030"), i.px(7, 7, "#fff0a0")))
icons['grilled_fish'] = dish("#b0a08a", "#e0d0b0", lambda i: (i.px(11, 8, "#8a7a6a"), i.px(5, 8, "#8a7a6a"), i.px(8, 7, "#6a5a4a")))
icons['turnip_stew'] = dish("#b87aa8", "#e8d8e8", lambda i: (i.px(7, 6, "#5ab04a"), i.px(9, 7, "#f4f0f4")))
icons['strawberry_tart'] = dish("#e8c078", "#f8e0a0", lambda i: (i.px(6, 7, "#e0345a"), i.px(8, 6, "#e0345a"), i.px(10, 7, "#e0345a"), i.px(8, 8, "#ff8aa0")))
icons['kale_soup'] = dish("#4a9a52", "#8ad090", lambda i: (i.px(6, 7, "#2a7a3c"), i.px(9, 6, "#2a7a3c"), i.px(8, 8, "#d8f0d0")))
icons['hunters_stew'] = dish("#8a5a34", "#b88a58", lambda i: (i.px(6, 7, "#c85a4a"), i.px(9, 7, "#e8c878"), i.px(8, 6, "#5ab04a")))
icons['tomato_salad'] = dish("#78b848", "#a0d868", lambda i: (i.px(6, 7, "#e04a3a"), i.px(9, 7, "#e04a3a"), i.px(8, 8, "#e04a3a")))
icons['pumpkin_pie'] = dish("#e8902c", "#f8c060", lambda i: (i.px(6, 7, "#c86a10"), i.px(10, 8, "#c86a10"), i.px(8, 6, "#fff0c8")))

def river_king():
    i = Ic()
    i.ell(8, 8, 7, 3.6, "#2a5a6a"); i.ell(8, 8, 6, 2.6, "#3f8a9a")
    i.rect(3, 9, 12, 10, "#c8e0c0")        # belly
    i.rect(13, 6, 15, 10, "#e8a838")       # tail
    i.rect(1, 6, 2, 9, "#e8a838")
    i.px(3, 7, "#ffffff"); i.px(3, 7, "#101820")   # eye
    for x in (6, 8, 10):
        i.px(x, 5, "#e8c850")              # crest
    i.rect(5, 6, 11, 6, "#8ad0b8")
    return i
icons['river_king'] = river_king

def lantern_eel():
    i = Ic()
    pts = [(2, 6), (3, 5), (4, 5), (5, 6), (6, 8), (7, 9), (8, 10), (9, 10), (10, 9), (11, 8), (12, 7), (13, 7), (14, 8)]
    for k, (x, y) in enumerate(pts):
        r = 2 if k < 9 else 1
        for dy in range(r + 1):
            i.px(x, y + dy, "#2a4a3a" if dy == 0 else "#3e6e4e")
    for (x, y) in ((4, 7), (7, 11), (10, 10), (12, 8)):
        i.px(x, y, "#c8ff7a")
    i.px(2, 6, "#fff8a0"); i.px(1, 7, "#3e6e4e"); i.px(2, 8, "#3e6e4e")
    i.px(1, 3, "#c8ff7a"); i.px(2, 4, "#2a4a3a")
    return i
icons['lantern_eel'] = lantern_eel

def anvil_sturgeon():
    i = fish("#5a626e", "#c8ccd2", "#3a404a", big=True)
    for x in (5, 7, 9):
        i.px(x, 3, "#2a2e36"); i.px(x, 4, "#8a929e")
    i.px(0, 8, "#5a626e"); i.px(0, 9, "#3a404a"); i.px(1, 11, "#3a404a"); i.px(2, 11, "#3a404a")
    return i
icons['anvil_sturgeon'] = anvil_sturgeon

def glass_marlin():
    i = fish("#7ac8e8", "#f0fcff", "#3a7ab8", big=True)
    i.line(0, 6, 3, 8, "#d8f4ff")
    for x in range(5, 11):
        i.px(x, 2 + abs(x - 7) // 2, "#3a7ab8"); i.px(x, 3 + abs(x - 7) // 2, "#a8e0f8")
    i.px(8, 7, "#ffffff"); i.px(9, 8, "#ffffff")
    return i
icons['glass_marlin'] = glass_marlin

def old_barnacle():
    i = fish("#6a5e46", "#cbbd94", "#453c2c", big=True)           # a huge old cod, mossy brown
    for x, y in ((6, 4), (9, 5), (11, 7), (7, 8)):                # barnacle cones with dark mouths
        i.rect(x, y, x + 1, y + 1, "#e8e4d4"); i.px(x + 1, y + 1, "#8a8678")
        i.px(x, y, "#fffdf2")
    i.line(2, 11, 1, 13, "#cbbd94"); i.px(3, 12, "#cbbd94")       # chin barbel
    i.px(5, 3, "#4c7a34"); i.px(10, 3, "#4c7a34"); i.px(10, 2, "#6a9a44")   # weed it has gathered
    return i
icons['old_barnacle'] = old_barnacle

def tidebell_ray():
    i = Ic()                                          # seen from above: broad wings, whip tail, a bronze bell mark
    for y, x0, x1 in ((2, 7, 8), (3, 6, 9), (4, 5, 10), (5, 3, 12), (6, 1, 14), (7, 0, 15), (8, 2, 13), (9, 5, 10), (10, 6, 9)):
        i.rect(x0, y, x1, y, "#34507a")
    i.line(7, 2, 1, 7, "#6c8cc0"); i.line(8, 2, 10, 4, "#6c8cc0")                 # lit leading edge
    i.line(10, 9, 13, 8, "#223656"); i.line(6, 10, 3, 8, "#223656")
    i.px(6, 3, "#f4f8ff"); i.px(9, 3, "#f4f8ff")                                 # eyes
    i.rect(7, 5, 8, 5, "#ffd868"); i.rect(6, 6, 9, 7, "#e8a838"); i.rect(5, 8, 10, 8, "#c07c20"); i.px(7, 9, "#ffd868")   # the bell
    i.px(6, 6, "#fff4b0")
    i.line(8, 11, 8, 12, "#34507a"); i.line(8, 12, 11, 14, "#34507a"); i.px(12, 14, "#6c8cc0"); i.px(13, 13, "#6c8cc0")
    return i
icons['tidebell_ray'] = tidebell_ray

def crab_pot():
    i = Ic()
    i.ell(8, 9, 6, 5, "#a8885a")
    for x in (4, 6, 8, 10, 12):
        i.line(x, 5, x, 13, "#6a4e2a")
    i.line(3, 8, 13, 8, "#6a4e2a"); i.line(3, 11, 13, 11, "#6a4e2a")
    i.rect(6, 2, 9, 4, "#d8503a")      # float
    i.px(7, 2, "#ff9a80")
    return i
icons['crab_pot'] = crab_pot

def snare():
    i = Ic()
    i.line(2, 13, 14, 13, "#4c7a34")                 # grass strip
    i.rect(3, 6, 4, 12, "#8a5a32"); i.px(3, 6, "#c08a54")     # left stake
    i.rect(11, 6, 12, 12, "#6e4626"); i.px(11, 6, "#a8743e")  # right stake
    i.line(4, 6, 11, 6, "#d8c8a0")                  # cord between stakes
    i.px(7, 5, "#f0e4c4"); i.px(8, 5, "#f0e4c4")
    for (x, y) in ((6, 7), (5, 8), (5, 9), (6, 10), (7, 11), (8, 11), (9, 10), (10, 9), (10, 8), (9, 7)):
        i.px(x, y, "#c4ccd8")                         # wire noose loop
    i.px(6, 7, "#e8eef6"); i.px(5, 8, "#e8eef6")
    return i
icons['snare'] = snare

def crab():
    i = Ic()
    i.ell(8, 9, 5.5, 3.6, "#d8583a"); i.ell(8, 8, 4, 2.4, "#ee7a58")
    i.rect(2, 5, 4, 7, "#d8583a"); i.rect(12, 5, 14, 7, "#d8583a")    # claws
    i.px(3, 4, "#ee7a58"); i.px(13, 4, "#ee7a58")
    for x in (4, 6, 10, 12):
        i.px(x, 13, "#a8402a")
    i.px(6, 7, "#ffffff"); i.px(10, 7, "#ffffff")
    return i
icons['crab'] = crab

# ---- cave / smelting items
def ore(rock, a, b, spots):
    i = Ic()
    i.ell(8, 9, 6, 4.5, rock)
    i.rect(4, 12, 12, 12, shade_hex(rock, 0.75))
    i.ell(7, 7, 3.4, 1.8, shade_hex(rock, 1.2))
    for (x, y) in spots:
        i.px(x, y, a); i.px(x + 1, y, b); i.px(x, y + 1, b)
    return i

def shade_hex(h, k):
    c = C(h)
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (255,)

icons['copper_ore'] = lambda: ore("#8a7a6c", "#e87a38", "#7ac098", [(5, 8), (9, 10), (10, 7)])
icons['iron_ore'] = lambda: ore("#868082", "#e0b898", "#a87c60", [(5, 9), (9, 7), (10, 10)])
def coal():
    i = ore("#5a5660", "#26242c", "#14121a", [(5, 8), (9, 10), (10, 7), (7, 11)])
    i.px(6, 6, "#8a90b0"); i.px(10, 8, "#8a90b0")
    return i
icons['coal'] = coal

def bar(top, mid, low, hi):
    i = Ic()
    i.rect(3, 6, 12, 11, mid)
    i.rect(5, 4, 13, 7, top)       # top face
    i.rect(3, 8, 12, 11, mid)
    i.rect(3, 10, 12, 11, low)
    i.rect(12, 6, 13, 10, low)
    i.px(5, 4, hi); i.px(6, 4, hi); i.px(4, 8, hi); i.px(5, 8, hi)
    return i
icons['copper_bar'] = lambda: bar("#f0a068", "#d4814a", "#a85a2a", "#ffe0b8")
icons['iron_bar'] = lambda: bar("#d8e0ea", "#b8c0cc", "#7a8494", "#ffffff")

# ---- deep mine items
icons['silver_ore'] = lambda: ore("#686c80", "#eef8ff", "#8cb0e4", [(5, 8), (9, 10), (10, 7), (7, 11)])
icons['gold_ore'] = lambda: ore("#7a6252", "#ffe060", "#d89420", [(5, 8), (9, 10), (10, 7), (7, 11), (6, 6)])
icons['silver_bar'] = lambda: bar("#f4fbff", "#c4dcf4", "#7e9cca", "#ffffff")
icons['gold_bar'] = lambda: bar("#ffe468", "#f2bc2c", "#bc7c14", "#fffbd0")

def warden_core():
    i = Ic()                                          # glowing amber heart held in stone claws
    for y, w in ((2, 0), (3, 1), (4, 2), (5, 3), (6, 4), (7, 5), (8, 5), (9, 4), (10, 3), (11, 2), (12, 1), (13, 0)):
        i.rect(8 - w, y, 8 + w, y, "#e87018")
    for y, w in ((4, 0), (5, 1), (6, 2), (7, 3), (8, 3), (9, 2), (10, 1)):
        i.rect(8 - w, y, 8 + w, y, "#ffb02c")
    i.ell(7.5, 7, 1.8, 2, "#ffe26e")
    i.px(7, 6, "#fffbe0"); i.px(7, 5, "#fffbe0"); i.px(6, 6, "#fffbe0")
    for x, y in ((11, 9), (10, 10), (9, 11), (12, 8), (8, 12)):
        i.px(x, y, "#963e12")
    i.rect(2, 10, 4, 12, "#706664"); i.rect(3, 13, 6, 14, "#706664"); i.px(2, 10, "#a89a8a"); i.px(3, 10, "#a89a8a")
    i.rect(12, 10, 14, 12, "#564c50"); i.rect(10, 13, 13, 14, "#564c50"); i.px(12, 10, "#8c8078")
    i.px(2, 9, "#729632"); i.px(3, 9, "#4e7430")        # a bit of moss
    return i
icons['warden_core'] = warden_core

def pickaxe_gold():
    i = Ic()                                          # same silhouette as the copper / iron pickaxes
    for y, xs in ((2, (7, 8, 9)), (3, (5, 6, 10, 11)), (4, (4, 5, 6, 7, 8, 9, 10)), (5, (3, 4, 5, 9, 10, 11)),
                  (6, (3, 4, 12)), (7, (4,))):
        for x in xs:
            i.px(x, y, "#f2bc2c")
    for x, y in ((7, 2), (8, 2), (9, 2), (5, 3), (6, 3)):
        i.px(x, y, "#fff0a0")
    for x, y in ((11, 5), (12, 6)):
        i.px(x, y, "#bc7c14")
    i.px(11, 6, "#825832")
    for x, y in ((9, 7), (10, 6), (8, 8), (7, 9), (6, 10), (5, 11), (4, 12), (3, 13)):
        i.px(x, y, "#825832")
    i.px(8, 2, "#fffbe0")
    return i
icons['pickaxe_gold'] = pickaxe_gold

def deep_lamp():
    i = Ic()                                          # brass miner's lantern with a teal-white flame
    i.rect(6, 1, 9, 1, "#d8a838"); i.px(5, 2, "#d8a838"); i.px(10, 2, "#a87820")   # carry loop
    i.rect(5, 3, 10, 3, "#f0c850"); i.rect(4, 4, 11, 4, "#d8a838")                 # cap
    i.rect(4, 5, 11, 11, "#58d8c8")                                                # glass
    i.ell(7.5, 8.5, 2.4, 2.8, "#a8fff0")
    i.rect(7, 7, 8, 10, "#f0fffc"); i.px(7, 6, "#f0fffc")
    i.rect(4, 5, 4, 11, "#d8a838"); i.rect(11, 5, 11, 11, "#a87820")               # cage bars
    i.px(5, 5, "#ffffff"); i.px(5, 6, "#ffffff")
    i.rect(4, 12, 11, 12, "#f0c850"); i.rect(3, 13, 12, 14, "#a87820")             # base
    i.rect(3, 13, 12, 13, "#d8a838")
    return i
icons['deep_lamp'] = deep_lamp

def bat_wing():
    i = Ic()
    # membrane: fan from the wrist (3,4) with a scalloped lower edge
    edge = {3: 12, 4: 12, 5: 10, 6: 12, 7: 12, 8: 10, 9: 12, 10: 12, 11: 10, 12: 11, 13: 8}
    for x, yb in edge.items():
        top = 4 + max(0, (x - 3)) // 3 if x > 6 else 4
        top = 4 if x < 8 else 4 + (x - 7)
        for y in range(top, yb + 1):
            i.px(x, y, "#5a4670" if y < yb else "#3e2e52")
    # finger bones
    i.line(3, 4, 5, 10, "#a890c0"); i.line(3, 4, 8, 10, "#a890c0"); i.line(3, 4, 11, 10, "#a890c0")
    i.line(2, 3, 13, 5, "#c8b0d8")   # leading arm
    i.px(2, 4, "#c8b0d8"); i.px(2, 2, "#e8d8f0")
    i.px(6, 6, "#7a6090"); i.px(9, 6, "#7a6090")
    return i
icons['bat_wing'] = bat_wing

def raw_meat():
    i = Ic()
    i.ell(8, 9, 6, 4.5, "#c8403c")
    i.ell(7, 8, 3.6, 2, "#e0605a")
    i.rect(4, 12, 12, 12, "#9a2c2c")
    i.ell(10, 10, 2.2, 1.6, "#f0d8c8")   # fat marbling
    i.px(10, 10, "#ffffff")
    i.px(6, 7, "#ff9a90"); i.px(5, 8, "#ff9a90")
    i.rect(12, 5, 14, 6, "#f4ecd8"); i.px(14, 4, "#f4ecd8"); i.px(14, 7, "#f4ecd8")  # bone knob
    i.px(11, 7, "#d8c8a8"); i.px(12, 8, "#d8c8a8")
    return i
icons['raw_meat'] = raw_meat

def hide():
    i = Ic()
    i.rect(4, 4, 11, 12, "#a8743f")
    i.rect(2, 5, 4, 7, "#a8743f"); i.rect(11, 5, 13, 7, "#a8743f")      # front legs
    i.rect(3, 11, 5, 14, "#a8743f"); i.rect(10, 11, 12, 14, "#a8743f")  # hind legs
    i.rect(6, 3, 9, 3, "#a8743f")                                       # neck
    i.rect(9, 5, 11, 12, "#8a5a34"); i.rect(4, 12, 11, 12, "#8a5a34")   # shade
    for (x, y) in ((6, 6), (7, 9), (5, 10), (8, 7)):
        i.px(x, y, "#c8944f")                                           # fur flecks
    i.px(5, 5, "#e8b878"); i.px(6, 5, "#e8b878"); i.px(3, 6, "#e8b878")
    i.px(8, 10, "#6a4026"); i.px(7, 11, "#6a4026")
    return i
icons['hide'] = hide

def feather():
    i = Ic()
    # diagonal vane (leaf shape) with a centre quill running bottom-left to top-right
    for k in range(10):
        x, y = 4 + k, 12 - k
        w = 2 if 2 <= k <= 7 else 1
        for t in range(1, w + 1):
            i.px(x - t, y - t + 1, "#f4f0e4" if k % 2 else "#dcd8c8")    # upper-left barbs
            i.px(x + t, y + t - 1, "#e4e0d0" if k % 2 else "#c8c4b4")    # lower-right barbs
    i.line(3, 13, 13, 3, "#a89878")      # quill
    i.px(2, 14, "#8a7a60")
    i.px(8, 6, "#ffffff"); i.px(9, 5, "#ffffff")
    return i
icons['feather'] = feather

def leather_boots():
    i = Ic()
    for (x0, x1) in ((3, 7), (9, 13)):
        i.rect(x0, 3, x1 - 1, 9, "#8a5a34")          # shaft
        i.rect(x0, 9, x1 + 1, 12, "#a8743f")         # foot
        i.rect(x0, 12, x1 + 1, 13, "#4a2c18")        # sole
        i.rect(x0, 3, x1 - 1, 4, "#c8944f")          # cuff
        i.px(x0 + 1, 6, "#c8944f"); i.px(x0 + 1, 7, "#6a4026")   # lace/stitch
        i.px(x1 + 1, 10, "#c8944f")
    return i
icons['leather_boots'] = leather_boots

def club_icon(band, band_l):
    def f():
        i = Ic()
        i.line(3, 13, 11, 5, "#8a5a34"); i.line(4, 13, 12, 5, "#a8743f")     # shaft
        i.ell(11, 5, 3.2, 3.2, "#a8743f"); i.px(10, 4, "#c8944f"); i.px(12, 6, "#6a4026")   # head
        i.line(9, 8, 13, 4, band); i.line(10, 8, 14, 4, band_l)                 # metal band
        i.px(3, 14, "#6a4026"); i.px(2, 14, "#6a4026")
        return i
    return f
icons['club_copper'] = club_icon("#b8602c", "#e0904c")
icons['club_iron'] = club_icon("#7a8494", "#c4ccd8")

# ---- artisan goods ----
def cheese():
    i = Ic()
    # cut wedge: pale top face, yellow cut side with holes, orange rind at the back
    for y, (a, b) in enumerate(((10, 12), (8, 13), (6, 13), (4, 13), (2, 13))):
        i.rect(a, 3 + y, b, 3 + y, "#fbe68a")
    i.rect(2, 8, 13, 12, "#eebc3c")
    i.rect(2, 8, 13, 8, "#fff2b0")
    i.rect(2, 12, 13, 12, "#c8902a")
    i.rect(13, 4, 13, 12, "#d88a28")
    for (x, y) in ((4, 10), (5, 10), (4, 11), (5, 11), (9, 9), (10, 11), (11, 11), (10, 5)):
        i.px(x, y, "#b47c20")
    return i
icons['cheese'] = cheese

def goat_cheese():
    i = Ic()
    # white soft log with a cut round face, herbs, resting on a green leaf
    i.rect(2, 12, 13, 13, "#5c8c3a"); i.px(14, 12, "#5c8c3a"); i.rect(3, 12, 8, 12, "#86b052")
    i.rect(5, 5, 12, 11, "#f4efdc")
    i.ell(12, 8, 2, 3.4, "#e0d8bc")
    i.rect(5, 5, 11, 5, "#ffffff"); i.rect(5, 11, 11, 11, "#cfc6a8")
    i.ell(5, 8, 2.6, 3.4, "#fffdf2")
    i.ell(5, 8, 1.2, 1.8, "#efe8d0")
    for (x, y) in ((8, 6), (10, 7), (9, 9), (7, 10), (12, 7)):
        i.px(x, y, "#5c8c3a")
    return i
icons['goat_cheese'] = goat_cheese

def cloth():
    i = Ic()
    # folded bolt of woven teal cloth with a cream stripe and a loose fringe
    i.rect(3, 3, 13, 6, "#7cc4bc"); i.rect(3, 3, 13, 3, "#b4e4da")
    i.rect(2, 7, 12, 9, "#4e9c98"); i.rect(2, 7, 12, 7, "#8cd0c6")
    i.rect(3, 10, 13, 12, "#3a7e80"); i.rect(3, 10, 13, 10, "#68b0aa")
    for y in range(3, 13):
        i.px(9, y, "#f0e2b8"); i.px(10, y, "#d8c490")
    for (x, y) in ((4, 5), (6, 4), (5, 8), (7, 9), (4, 11), (6, 12), (12, 5), (12, 11)):
        i.px(x, y, "#2e6a6c")
    for x in (3, 5, 7):
        i.px(x, 13, "#8cd0c6")
    return i
icons['cloth'] = cloth

def _jar(i, liquid, light, dark):
    i.rect(5, 4, 10, 4, "#cfe4e4")                       # neck
    i.rect(3, 5, 12, 13, liquid); i.rect(4, 14, 11, 14, dark)
    i.rect(3, 5, 12, 5, "#e4f4f2")                       # glass shoulder
    i.rect(11, 6, 12, 13, dark)
    i.rect(4, 6, 4, 12, light)

def pickles():
    i = Ic()
    _jar(i, "#b8bc58", "#e8ec9c", "#848a34")
    i.rect(4, 1, 11, 3, "#a8a4ac"); i.rect(4, 1, 11, 1, "#d8d4dc"); i.rect(10, 2, 11, 3, "#74707a")
    for x, y0 in ((5, 7), (8, 6)):
        i.rect(x, y0, x + 1, y0 + 6, "#3e6e28")
        i.rect(x, y0, x, y0 + 5, "#6a9c3a")
        i.px(x, y0 + 2, "#a8c860"); i.px(x + 1, y0 + 4, "#a8c860")
    i.px(10, 8, "#d85030"); i.px(10, 12, "#f0e8c0")
    return i
icons['pickles'] = pickles

def jam():
    i = Ic()
    _jar(i, "#b82c44", "#f07880", "#7c1830")
    # checked cloth cover tied with string
    i.rect(5, 1, 10, 1, "#f4ecd8"); i.rect(4, 2, 11, 3, "#f4ecd8"); i.rect(3, 3, 12, 3, "#f4ecd8")
    for (x, y) in ((5, 1), (7, 1), (9, 1), (4, 2), (6, 2), (8, 2), (10, 2), (3, 3), (5, 3), (7, 3), (9, 3), (11, 3)):
        i.px(x, y, "#d84848")
    i.rect(5, 4, 10, 4, "#c8a060")
    i.rect(5, 8, 10, 12, "#f4e8c8")                      # label with a berry
    i.rect(7, 10, 8, 11, "#c82c40"); i.px(7, 9, "#4c8030"); i.px(8, 9, "#4c8030")
    return i
icons['jam'] = jam

def pumpkin_butter():
    i = Ic()
    # squat crock of orange spread with a wooden lid and a pumpkin label
    i.rect(4, 2, 11, 3, "#a6703f"); i.rect(4, 2, 11, 2, "#d09858")
    i.rect(7, 1, 8, 1, "#8a5a34")
    i.rect(3, 4, 12, 5, "#f08c24"); i.rect(3, 4, 12, 4, "#ffb850")
    i.rect(2, 6, 13, 13, "#e0d0ac"); i.rect(3, 14, 12, 14, "#b49c74")
    i.rect(12, 6, 13, 13, "#bca880"); i.rect(3, 6, 3, 12, "#f8eed4")
    i.px(5, 6, "#f08c24"); i.px(5, 7, "#f08c24"); i.px(10, 6, "#f08c24")   # drips
    i.ell(7.5, 10.5, 3.3, 2.4, "#e8741c")
    i.rect(6, 9, 6, 12, "#ffa844"); i.rect(9, 9, 9, 12, "#b45210")
    i.px(7, 7, "#4c7a2c"); i.px(8, 8, "#4c7a2c")
    return i
icons['pumpkin_butter'] = pumpkin_butter

GLOW = {'old_barnacle': (150, 230, 170, 100), 'tidebell_ray': (255, 214, 110, 120), 'warden_core': (255, 170, 50, 110), 'deep_lamp': (110, 255, 230, 100), 'lantern_eel': (170, 255, 110, 100), 'anvil_sturgeon': (255, 200, 80, 100), 'glass_marlin': (190, 240, 255, 110), 'glow_bait': (96, 240, 176, 120), 'golden_koi': (255, 224, 96, 90), 'river_king': (255, 200, 80, 110), 'glacier_pike': (190, 235, 255, 110)}

def scarecrow_icon():
    i = Ic()
    i.rect(7, 4, 8, 14, "#8a5a34"); i.px(7, 6, "#a8743f"); i.px(7, 9, "#a8743f")      # post
    i.rect(2, 6, 13, 7, "#a8743f"); i.rect(2, 7, 13, 7, "#8a5a34")                     # crossbar
    i.rect(5, 7, 10, 11, "#c8a45a"); i.rect(5, 7, 6, 11, "#e0c078"); i.rect(10, 8, 10, 11, "#a8843c")  # shirt
    i.px(7, 9, "#8a6a2c"); i.px(8, 10, "#8a6a2c")
    i.px(1, 7, "#f0d060"); i.px(1, 6, "#f0d060"); i.px(14, 7, "#f0d060"); i.px(14, 8, "#d8b040")  # straw hands
    i.rect(6, 3, 9, 5, "#d8bc84"); i.px(6, 3, "#f0dca4")                               # sack head
    i.px(7, 4, "#2a1a10"); i.px(9, 4, "#2a1a10")                                       # eyes
    i.rect(5, 2, 10, 2, "#7a4a24"); i.rect(7, 0, 8, 1, "#8a5a34"); i.px(7, 0, "#a8743f")  # hat
    i.px(4, 2, "#7a4a24"); i.px(11, 2, "#6a3c1c")
    return i
icons['scarecrow'] = scarecrow_icon

def franchise_deed():
    i = Ic()
    i.rect(2, 3, 13, 12, "#f0e0b0"); i.rect(2, 3, 13, 4, "#fff4d0"); i.rect(2, 11, 13, 12, "#d0b87c")
    i.rect(1, 2, 2, 13, "#d8b878"); i.rect(1, 2, 1, 13, "#f0d898")                      # left roll
    i.rect(13, 2, 14, 13, "#c0a060"); i.rect(14, 3, 14, 12, "#a88848")                  # right roll
    for y in (5, 7, 9):
        i.line(4, y, 10, y, "#8a6a3c")                                                  # text lines
    i.ell(9, 10, 2.6, 2.6, "#c8302c"); i.px(8, 9, "#f06858"); i.px(9, 9, "#f06858")     # wax seal
    i.px(10, 11, "#8a1c1c"); i.px(9, 11, "#a02424")
    i.px(8, 13, "#c8302c"); i.px(10, 13, "#a82424")                                     # ribbon tails
    return i
icons['franchise_deed'] = franchise_deed

def slime_gel():
    i = Ic()
    i.ell(8, 10, 6, 4.2, "#4aa84a")
    i.ell(8, 8, 4.6, 3.6, "#6ccc5c")
    i.ell(8, 7, 3, 2.4, "#8ee07a")
    i.rect(3, 12, 13, 13, "#2f7a38")
    i.px(6, 6, "#e8ffe0"); i.px(7, 6, "#e8ffe0"); i.px(5, 7, "#e8ffe0")
    i.px(10, 10, "#3a9040"); i.px(11, 9, "#3a9040")
    i.px(8, 4, "#6ccc5c"); i.px(8, 3, "#8ee07a")   # drip tip
    return i
icons['slime_gel'] = slime_gel

def crab_shell():
    i = Ic()
    i.ell(8, 9, 6.5, 5, "#8a7a6c")
    i.ell(7, 8, 5, 3.6, "#a89886")
    i.rect(3, 12, 13, 13, "#5e5248")
    i.rect(11, 6, 13, 12, "#6e6256")                   # shaded right edge
    i.line(8, 5, 8, 12, "#6e6256")                     # centre ridge
    i.line(4, 8, 7, 9, "#6e6256"); i.line(12, 8, 9, 9, "#6e6256")
    i.px(5, 6, "#d8ccb8"); i.px(6, 6, "#d8ccb8"); i.px(4, 7, "#d8ccb8")
    i.px(6, 11, "#c0b098"); i.px(10, 11, "#7a6c5e")
    return i
icons['crab_shell'] = crab_shell

def vest_icon(base, light, dark, trim):
    def f():
        i = Ic()
        i.rect(3, 3, 12, 13, base)
        i.rect(3, 3, 5, 4, light); i.rect(10, 3, 12, 4, light)               # shoulders
        i.rect(6, 3, 9, 5, (0, 0, 0, 0)) if False else None
        for y in range(3, 6):
            for x in (6, 7, 8, 9):
                i.p.pop((x, y), None)                                        # neck hole
        i.px(6, 6, trim); i.px(9, 6, trim); i.px(7, 5, dark); i.px(8, 5, dark)
        i.line(7, 6, 7, 13, dark); i.line(8, 6, 8, 13, dark)                 # front opening
        i.rect(3, 12, 12, 13, dark)                                          # hem
        i.rect(11, 5, 12, 11, dark)                                          # shaded side
        i.rect(3, 5, 4, 10, light)
        for y in (8, 10):
            i.px(6, y, trim); i.px(9, y, trim)                               # studs
        return i
    return f
icons['copper_vest'] = vest_icon("#b8602c", "#e0904c", "#8a4420", "#f4c070")
icons['iron_vest'] = vest_icon("#7a8494", "#c4ccd8", "#545e6c", "#e8eef6")

def engine_kit():
    i = Ic()
    i.rect(4, 6, 11, 12, "#6a7280"); i.rect(4, 6, 11, 7, "#9aa4b4"); i.rect(4, 12, 11, 12, "#444c58")
    i.rect(10, 7, 11, 11, "#545e6c")
    for x in (5, 7, 9):
        i.rect(x, 3, x + 1, 5, "#8a94a4"); i.px(x, 3, "#c4ccd8")             # cylinder heads
    i.rect(1, 9, 3, 10, "#b8602c"); i.px(1, 9, "#e0904c")                     # side pipe
    i.rect(12, 8, 14, 9, "#b8602c"); i.px(12, 8, "#e0904c")
    i.rect(13, 10, 14, 12, "#b8602c")
    i.px(6, 9, "#d8d0c0"); i.px(7, 9, "#d8d0c0"); i.px(6, 10, "#a89886")      # bolt/plate
    i.px(8, 10, "#f0c040")
    i.rect(5, 13, 10, 13, "#2a2e36")
    return i
icons['engine_kit'] = engine_kit

def grip_tyres():
    i = Ic()
    i.ell(8, 8, 6.5, 6.5, "#2c2c34")
    i.ell(8, 8, 3.6, 3.6, "#9aa4b4")
    i.ell(8, 8, 2.2, 2.2, "#6a7280")
    i.px(8, 8, "#c4ccd8")
    for a in range(12):                                                       # tread blocks
        import math
        x = 8 + 5.6 * math.cos(a * math.pi / 6); y = 8 + 5.6 * math.sin(a * math.pi / 6)
        i.px(round(x), round(y), "#5a5a66")
    i.px(4, 4, "#4a4a56"); i.px(5, 3, "#4a4a56")                              # sidewall highlight
    return i
icons['grip_tyres'] = grip_tyres

def bumper_guard():
    i = Ic()
    i.rect(1, 6, 14, 9, "#9aa4b4"); i.rect(1, 6, 14, 6, "#e8eef6"); i.rect(1, 9, 14, 9, "#545e6c")
    i.rect(1, 7, 14, 8, "#7a8494")
    i.rect(0, 7, 0, 8, "#7a8494"); i.rect(15, 7, 15, 8, "#545e6c")
    i.rect(3, 10, 4, 13, "#6a7280"); i.rect(11, 10, 12, 13, "#6a7280")        # mounts
    i.px(3, 10, "#9aa4b4"); i.px(11, 10, "#9aa4b4")
    i.px(3, 7, "#e8eef6"); i.px(12, 7, "#e8eef6")                             # bolts
    return i
icons['bumper_guard'] = bumper_guard

def lockpick_set():
    i = Ic()
    i.rect(2, 7, 13, 13, "#8a5a32"); i.rect(2, 7, 13, 7, "#b88050"); i.rect(2, 13, 13, 13, "#5e3c20")   # leather roll
    i.rect(2, 7, 2, 13, "#b88050"); i.rect(13, 8, 13, 13, "#5e3c20")
    i.rect(2, 10, 13, 10, "#6e4626")                                          # pocket seam
    i.rect(6, 6, 7, 14, "#d8c8a0"); i.px(6, 6, "#f0e4c4"); i.px(7, 14, "#a89870")   # tie strap
    i.px(7, 10, "#a89870")
    i.line(4, 6, 4, 2, "#c4ccd8"); i.px(3, 2, "#e8eef6"); i.px(4, 1, "#e8eef6")      # pick with hook
    i.line(8, 6, 8, 1, "#9aa4b4"); i.px(9, 1, "#e8eef6"); i.px(8, 0, "#e8eef6")
    i.line(11, 6, 11, 3, "#c4ccd8"); i.px(11, 2, "#e8eef6"); i.px(12, 2, "#e8eef6")
    return i
icons['lockpick_set'] = lockpick_set

def leather():
    i = Ic()
    i.rect(3, 4, 12, 12, "#c8955a")
    i.rect(3, 4, 12, 5, "#e0b077")                    # lit top fold
    i.rect(3, 10, 12, 12, "#a4733f")                  # shaded lower fold
    i.rect(11, 5, 12, 12, "#a4733f")
    i.line(4, 8, 11, 8, "#a4733f")                    # fold crease
    i.line(4, 7, 11, 7, "#dcaa70")
    i.px(2, 6, "#c8955a"); i.px(13, 9, "#a4733f"); i.px(13, 10, "#a4733f")
    for x in (5, 7, 9):
        i.px(x, 11, "#8a5c30")                        # grain flecks
    i.px(4, 4, "#f4d29a"); i.px(5, 4, "#f4d29a")
    return i
icons['leather'] = leather

def jerky():
    i = Ic()
    for (x0, y0, x1, y1, c, h) in ((2, 11, 12, 4, "#7a3a2c", "#a85a44"), (4, 13, 14, 6, "#6a3026", "#965040"), (1, 8, 9, 2, "#85402f", "#b46048")):
        i.line(x0, y0, x1, y1, c); i.line(x0, y0 + 1, x1, y1 + 1, c); i.line(x0 + 1, y0 - 1, x1 + 1, y1 - 1, h)
    for (x, y) in ((6, 8), (9, 7), (8, 11), (11, 9)):
        i.px(x, y, "#4a201a")                         # dark dried streaks
    i.px(4, 10, "#d08a70"); i.px(7, 6, "#d08a70"); i.px(10, 8, "#d08a70")
    return i
icons['jerky'] = jerky

def snare_bait():
    i = Ic()
    i.ell(8, 10, 5.2, 4.2, "#d8c498")                 # pouch
    i.rect(4, 12, 12, 13, "#b09c72")
    i.ell(6.5, 9, 2.6, 2, "#ece0bc")
    i.rect(6, 5, 10, 6, "#d8c498")                    # gathered neck
    i.rect(6, 6, 10, 6, "#b09c72")
    i.rect(6, 7, 10, 7, "#9a4a38")                    # cord tie
    i.px(11, 7, "#9a4a38"); i.px(11, 8, "#9a4a38"); i.px(5, 8, "#9a4a38")
    i.px(10, 4, "#d8c498"); i.px(6, 4, "#d8c498")
    i.line(8, 4, 10, 0, "#f4f0e4"); i.line(8, 4, 9, 1, "#c8c4b4")   # feather
    i.px(7, 3, "#c84a4a"); i.px(6, 3, "#a83838")                    # meat bit
    i.px(9, 10, "#b09c72"); i.px(8, 12, "#ece0bc")
    return i
icons['snare_bait'] = snare_bait

def leather_vest():
    f = vest_icon("#9a6234", "#c48a50", "#6a4022", "#e8d8a8")()
    f.rect(11, 6, 11, 11, "#6a4022")
    for y in (7, 9, 11):
        f.px(4, y, "#e8d8a8")                         # stitching down the side
    f.line(3, 12, 12, 12, "#e8d8a8") if False else None
    for x in (4, 6, 9, 11):
        f.px(x, 12, "#e8d8a8")                        # hem stitching
    return f
icons['leather_vest'] = leather_vest

def arrow():
    i = Ic()
    i.line(4, 11, 11, 4, "#966438")                   # wooden shaft
    i.px(6, 9, "#ba844e"); i.px(9, 6, "#ba844e")
    for x, y in ((10, 3), (11, 3), (12, 3), (12, 4), (12, 5), (11, 4), (13, 2), (12, 2), (13, 3)):
        i.px(x, y, "#b0bac4")                         # steel head
    i.px(14, 1, "#e6ecf2"); i.px(12, 3, "#e6ecf2"); i.px(12, 5, "#6e7886"); i.px(12, 4, "#6e7886")
    for k in range(3):                                # fletching: white upper vane, red lower vane
        i.px(2 + k, 11 - k, "#f4f0e4"); i.px(1 + k, 11 - k, "#f4f0e4")
        i.px(4 + k, 13 - k, "#c84a4a"); i.px(4 + k, 12 - k, "#c84a4a")
    i.px(1, 12, "#c8c4b4"); i.px(3, 13, "#a83838")
    i.px(3, 12, "#966438"); i.px(2, 13, "#6a4022")    # nock
    return i
icons['arrow'] = arrow

def shell():
    i = Ic()                                          # scallop: fan of ribs over a hinge
    i.ell(8, 7.5, 6.2, 5.4, "#f0b49a")
    for x in range(S):
        for y in range(11, S):
            i.p.pop((x, y), None)
    i.rect(5, 11, 10, 11, "#e09a84"); i.rect(6, 12, 9, 13, "#d08672"); i.rect(5, 13, 10, 13, "#b86e60")
    for x1, y1 in ((3, 6), (5, 3), (8, 2), (11, 3), (13, 6)):
        i.line(8, 11, x1, y1, "#c87466")
    for x, y in ((3, 8), (4, 5), (6, 4), (7, 3), (6, 5), (4, 6)):
        i.px(x, y, "#ffe4cc")
    i.px(12, 9, "#d08672"); i.px(13, 8, "#d08672"); i.px(11, 10, "#d08672")
    return i
icons['shell'] = shell

def sea_glass():
    i = Ic()                                          # two frosted tumbled shards
    for y, x0, x1 in ((2, 5, 7), (3, 4, 9), (4, 3, 9), (5, 3, 10), (6, 2, 10), (7, 2, 9), (8, 3, 8), (9, 4, 6)):
        i.rect(x0, y, x1, y, "#4cc4a4")
    i.line(5, 3, 3, 6, "#b8f4dc"); i.line(6, 3, 5, 4, "#b8f4dc"); i.px(5, 3, "#ffffff")
    i.line(9, 5, 7, 8, "#2e9484"); i.line(10, 6, 8, 8, "#2e9484"); i.px(5, 9, "#2e9484"); i.px(6, 9, "#2e9484")
    for y, x0, x1 in ((9, 10, 11), (10, 8, 13), (11, 7, 14), (12, 7, 13), (13, 9, 12)):
        i.rect(x0, y, x1, y, "#5a9ee0")
    i.line(8, 11, 10, 10, "#c4e4ff"); i.px(9, 11, "#c4e4ff")
    i.line(10, 13, 12, 13, "#3a6cb0"); i.line(12, 12, 14, 11, "#3a6cb0")
    i.px(12, 3, "#ffffff"); i.px(12, 2, "#b8f4dc"); i.px(12, 4, "#b8f4dc"); i.px(11, 3, "#b8f4dc"); i.px(13, 3, "#b8f4dc")
    return i
icons['sea_glass'] = sea_glass

def pearl():
    i = Ic()
    i.ell(8, 8, 5.2, 5.2, "#b8b0cc")                  # lilac rim
    i.ell(7.4, 7.4, 4.3, 4.3, "#e4dcec")
    i.ell(6.8, 6.8, 2.8, 2.8, "#faf4f4")
    i.rect(5, 5, 6, 6, "#ffffff"); i.px(7, 5, "#ffffff")
    for x, y in ((11, 9), (10, 10), (9, 11)):
        i.px(x, y, "#f0c4d4")                         # pink reflected light
    for x, y in ((12, 10), (11, 11), (10, 12), (8, 13), (9, 12)):
        i.px(x, y, "#8c84a8")
    i.px(11, 6, "#c4e4ec"); i.px(12, 7, "#c4e4ec")
    return i
icons['pearl'] = pearl

def kelp():
    i = Ic()                                          # three wavy olive-green fronds from one holdfast
    def frond(pts, c, h):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            i.line(x0, y0, x1, y1, c); i.line(x0 + 1, y0, x1 + 1, y1, c)
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            i.line(x0, y0, x1, y1, h)
    frond([(7, 12), (3, 9), (4, 6), (2, 3)], "#4e7a2c", "#78a43c")
    frond([(8, 12), (11, 9), (10, 6), (12, 3)], "#3c6428", "#5e8a30")
    frond([(7, 12), (6, 8), (8, 5), (6, 1)], "#5e8a30", "#a4c850")
    i.rect(5, 12, 10, 13, "#6a5428"); i.rect(6, 12, 8, 12, "#947838")
    i.px(5, 8, "#c4a848"); i.px(10, 8, "#c4a848")      # air bladders
    return i
icons['kelp'] = kelp

def acorn():
    i = Ic()
    i.ell(7.5, 10, 4, 4.5, "#c98a3c"); i.rect(6, 8, 6, 12, "#e8b060"); i.ell(7.5, 6, 5, 2.5, "#7a5030"); i.rect(4, 5, 7, 5, "#9c6c40"); i.rect(8, 2, 9, 3, "#5e3c22")
    return i

def pine_cone():
    i = Ic()
    i.ell(7.5, 9, 4, 5.5, "#8a5630")
    for y in (6, 9, 12):
        for x in (5, 8, 11):
            i.px(x - (y % 2), y, "#c0884c"); i.px(x - (y % 2), y + 1, "#5e381e")
    i.rect(7, 2, 8, 3, "#4a7a3a")
    return i

def sap():
    i = Ic()
    i.ell(7.5, 10.5, 4.5, 3.8, "#e09a20"); i.line(8, 2, 8, 8, "#e09a20"); i.rect(7, 5, 9, 8, "#e09a20"); i.rect(5, 9, 6, 11, "#ffd860"); i.rect(9, 12, 10, 12, "#a86410")
    return i

def hardwood():
    i = Ic()
    i.rect(2, 6, 11, 12, "#6e3c26"); i.rect(2, 6, 11, 7, "#92583a"); i.line(3, 10, 8, 10, "#4a2618"); i.ell(11, 9, 3, 3.4, "#c47c48"); i.ell(11, 9, 1.2, 1.5, "#8a4c2c")
    return i

for _f in (acorn, pine_cone, sap, hardwood):
    icons[_f.__name__] = _f

def sword_icon(light, mid, dark):
    """Same drawing as held frame 9 in gen_tools.py, in any blade metal."""
    def f():
        i = Ic()
        for x in range(7, 13):
            i.px(x, 14 - x, light); i.px(x, 15 - x, mid); i.px(x + 1, 15 - x, dark)
        i.px(13, 1, light); i.px(14, 1, light); i.px(13, 2, mid)
        i.line(3, 7, 7, 11, "#5c463c"); i.px(3, 7, "#8c705c"); i.px(4, 8, "#7a6050")                    # crossguard
        i.px(4, 11, "#b0643c"); i.px(3, 12, "#703c26"); i.px(4, 10, "#8c4e30"); i.px(3, 11, "#b0643c")  # leather grip
        i.px(1, 13, "#e8a45c"); i.px(2, 13, "#d4803e"); i.px(1, 14, "#d4803e"); i.px(2, 14, "#965228")  # pommel
        return i
    return f
icons['sword'] = sword_icon("#fac882", "#d4803e", "#965228")
icons['sword_iron'] = sword_icon("#eef2f6", "#b0bac4", "#6e7886")

def spear():
    i = Ic()                                          # same drawing as held frame 10 in gen_tools.py
    for x in range(1, 9):
        i.px(x, 15 - x, "#ba844e" if x % 3 else "#96643a")
    for x, y in ((2, 14), (4, 12), (6, 10)):
        i.px(x, y, "#96643a")
    for y, x0, x1 in ((1, 12, 14), (2, 11, 14), (3, 10, 13), (4, 10, 13), (5, 10, 12), (6, 9, 9)):
        i.rect(x0, y, x1, y, "#b0bac4")
    for x, y in ((12, 1), (13, 1), (11, 2), (10, 3), (10, 4), (10, 5)):
        i.px(x, y, "#e8eef4")
    for x, y in ((14, 2), (13, 3), (13, 4), (12, 5), (11, 5)):
        i.px(x, y, "#6e7886")
    for x, y in ((11, 4), (12, 3), (13, 2)):
        i.px(x, y, "#8a94a2")
    for x, y, c in ((8, 7, "#d63e30"), (9, 7, "#d63e30"), (8, 6, "#f0644c"), (9, 8, "#a02824"), (9, 9, "#d63e30"), (9, 10, "#a02824"), (7, 6, "#d63e30")):
        i.px(x, y, c)
    return i
icons['spear'] = spear

def spear_iron():
    i = Ic()                                          # loose forged head: pointed leaf blade, pinched neck, bronze collar, socket, no shaft
    # u runs along the 45 degree axis toward the tip, v across it (negative = lit upper left)
    half = {13: 0, 12: 0, 11: 1, 10: 1, 9: 2, 8: 2, 7: 3, 6: 3, 5: 4, 4: 3, 3: 2, 2: 1, 1: 0, 0: 0, -1: 0}
    for y in range(S):
        for x in range(S):
            u, v = x - y, x + y - 15
            if u in half and abs(v) <= half[u]:
                i.px(x, y, "#6e7886" if v == 0 and 1 < u < 11 else "#e8eef4" if v < -1 else "#c4ccd6" if v < 0 else "#a4aeba" if v < 2 else "#6e7886")
            elif u in (-2, -3) and abs(v) <= 2:
                i.px(x, y, "#e8a45c" if v < 0 else "#b8702c")   # bronze collar
            elif -9 <= u <= -4 and abs(v) <= 1:
                i.px(x, y, "#c4ccd6" if v < 0 else "#8a94a2" if v == 0 else "#5a6270")
    i.px(3, 12, "#3c3a44")                            # hollow mouth for the shaft
    return i
icons['spear_iron'] = spear_iron

def smoke_bomb():
    i = Ic()                                          # round dark clay pot, cork neck, lit fuse
    i.ell(7, 10, 5.3, 4.6, "#5e4640")
    for x, y in ((11, 10), (11, 11), (10, 12), (9, 13), (8, 13), (7, 14), (6, 14)):
        if (x, y) in i.p:
            i.px(x, y, "#44302e")                     # shaded lower right
    i.ell(5.5, 8.8, 2.2, 1.7, "#86665a"); i.px(4, 8, "#c4a090"); i.px(5, 8, "#c4a090")
    i.line(4, 12, 10, 12, "#a87c50")                  # twine band
    i.rect(5, 4, 9, 5, "#8a6450"); i.rect(5, 4, 9, 4, "#b08868")                                        # rim
    i.px(8, 3, "#e8d4a0"); i.px(9, 2, "#e8d4a0"); i.px(10, 2, "#c8b480")                                # fuse
    i.px(12, 2, "#fff6c0"); i.px(12, 1, "#ffc83c"); i.px(13, 2, "#ffc83c"); i.px(12, 3, "#f07820"); i.px(11, 2, "#f07820")
    i.px(14, 0, "#ffc83c"); i.px(14, 4, "#f07820")    # sparks
    return i
icons['smoke_bomb'] = smoke_bomb

def fake_plates():
    i = Ic()                                          # two number plates, one over the other, with screw heads
    i.rect(3, 3, 14, 8, "#c9a02c"); i.rect(3, 3, 14, 3, "#e6c454")
    i.rect(1, 7, 12, 13, "#5a4a30")                   # shadow edge between the two
    i.rect(1, 8, 12, 13, "#e8e4d4"); i.rect(1, 8, 12, 8, "#fffdf2"); i.rect(1, 13, 12, 13, "#b4ae9c")
    i.rect(1, 8, 2, 13, "#3c64a8")                    # blue country band
    for x in (4, 6, 9, 11):
        i.rect(x, 10, x, 11, "#2c2a34")               # stamped digits
    i.px(7, 10, "#2c2a34")
    for x, y in ((4, 5), (13, 5)):
        i.px(x, y, "#6a5418")                         # screw holes
    return i
icons['fake_plates'] = fake_plates

# ---- Moon items
def moon_regolith():
    i = Ic()                                          # heap of grey dust and clods spilling round a tied sack
    i.ell(8, 8.5, 4.6, 4.4, "#8e8e94"); i.rect(6, 3, 10, 5, "#8e8e94")
    i.px(5, 2, "#a8a8ae"); i.px(6, 2, "#a8a8ae"); i.px(10, 2, "#74747c"); i.px(9, 3, "#8e8e94")   # gathered neck
    i.line(6, 4, 10, 4, "#c8a468")                    # twine tie
    i.ell(6.4, 7.4, 2.2, 2.0, "#acacb2"); i.px(5, 7, "#d6d6da"); i.px(6, 6, "#d6d6da")
    i.line(11, 8, 11, 11, "#6c6c74"); i.line(9, 12, 11, 11, "#6c6c74")
    i.rect(2, 12, 13, 13, "#9a9a9e"); i.rect(4, 11, 7, 11, "#bcbcc0"); i.rect(3, 14, 12, 14, "#6c6c74")  # spilled dust
    for x, y, c in ((3, 12, "#d6d6da"), (8, 13, "#d6d6da"), (11, 13, "#5a5a62"), (6, 13, "#6c6c74"), (14, 14, "#9a9a9e")):
        i.px(x, y, c)
    return i
icons['moon_regolith'] = moon_regolith

def lunar_ice():
    i = Ic()                                          # cluster of pale blue faceted crystals
    for x0, tip, w, base in ((6, 1, 4, 13), (2, 6, 3, 13), (11, 5, 3, 13)):
        for y in range(tip, base + 1):
            half = min(y - tip + 1, w)
            left = x0 + (w - half) // 2
            for k in range(half):
                x = left + k
                i.px(x, y, "#d4f4ff" if k < half / 2 else "#5ea8da" if k == half - 1 else "#96d2f2")
    i.rect(3, 13, 12, 14, "#5ea8da"); i.rect(4, 13, 7, 13, "#96d2f2")
    i.line(7, 4, 7, 9, "#ffffff"); i.px(3, 9, "#ffffff"); i.px(12, 8, "#ffffff"); i.line(10, 7, 10, 12, "#3c78b4")
    return i
icons['lunar_ice'] = lunar_ice

def ilmenite():
    i = Ic()                                          # angular dark violet ore with metallic silver facets
    for y, x0, x1 in ((3, 7, 9), (4, 5, 11), (5, 4, 12), (6, 3, 12), (7, 3, 13), (8, 2, 13), (9, 2, 14), (10, 2, 14), (11, 3, 13), (12, 3, 12), (13, 5, 11)):
        i.rect(x0, y, x1, y, "#4c3e60")
        for x in range(x0, x1 + 1):
            if x + y >= 21:
                i.px(x, y, "#30263e")
    for y, x0, x1, c in ((4, 6, 8, "#8c76ac"), (5, 5, 8, "#8c76ac"), (6, 5, 7, "#8c76ac"), (8, 8, 10, "#6e5a8c"), (9, 8, 11, "#6e5a8c"), (9, 3, 5, "#8c76ac"), (10, 4, 5, "#6e5a8c")):
        i.rect(x0, y, x1, y, c)
    for x, y in ((6, 4), (7, 4), (5, 5), (8, 8), (9, 8), (3, 9)):
        i.px(x, y, "#d8d4ee")
    i.px(6, 5, "#ffffff"); i.px(11, 6, "#b4a8d0"); i.px(7, 12, "#b4a8d0")
    return i
icons['ilmenite'] = ilmenite

def vine_fiber():
    i = Ic()                                          # a coil of green vine tied with a tan knot
    for cx, cy, rx, ry in ((8, 9, 6, 5),):
        i.ell(cx, cy, rx, ry, "#2f7a3c")
        i.ell(cx, cy, rx - 2, ry - 2, "#4ea64e")
        i.ell(cx, cy, 2, 1.4, "#1d4a28")
    i.line(3, 6, 7, 4, "#8ed46a"); i.line(10, 4, 13, 7, "#8ed46a")
    i.rect(7, 12, 9, 14, "#c89a5a"); i.px(7, 12, "#e6c084")
    i.line(12, 3, 14, 1, "#4ea64e"); i.px(14, 2, "#8ed46a"); i.px(13, 1, "#8ed46a")
    return i
icons['vine_fiber'] = vine_fiber

def sun_amber():
    i = Ic()                                          # a warm honey drop with a speck caught inside
    i.ell(8, 10, 5, 4.6, "#c8741c")
    i.rect(6, 3, 9, 7, "#c8741c"); i.px(7, 2, "#c8741c"); i.px(8, 2, "#c8741c")
    i.ell(7.5, 9.5, 3.4, 3.2, "#f2a62c")
    i.rect(6, 6, 7, 8, "#ffd25a"); i.px(6, 5, "#fff0b0")
    i.px(9, 10, "#5a2c0c"); i.px(10, 11, "#5a2c0c")
    return i
icons['sun_amber'] = sun_amber

def verdant_crystal():
    i = Ic()                                          # a green-cyan shard cluster on dark stone
    for x0, tip, w, base in ((6, 1, 4, 12), (2, 6, 3, 12), (11, 5, 3, 12)):
        for y in range(tip, base + 1):
            half = min(y - tip + 1, w)
            left = x0 + (w - half) // 2
            for k in range(half):
                i.px(left + k, y, "#c8ffe0" if k < half / 2 else "#1e9c7c" if k == half - 1 else "#48d8a4")
    i.rect(2, 13, 13, 14, "#3a3448"); i.rect(3, 13, 7, 13, "#5a526c")
    i.line(7, 4, 7, 8, "#ffffff")
    return i
icons['verdant_crystal'] = verdant_crystal

def strider_plume():
    i = Ic()                                          # a coral crest feather with a teal tip
    i.line(3, 14, 12, 3, "#f4e6c8")
    for k in range(8):
        x, y = 4 + k, 12 - k
        c = "#2fb8a8" if k >= 6 else "#ef6a48" if k % 2 else "#ff9266"
        i.line(x, y, x - 3, y - 1, c)
        i.line(x, y, x + 1, y + 3, c)
    i.line(4, 13, 12, 4, "#f4e6c8")
    return i
icons['strider_plume'] = strider_plume

def rose_salt():
    i = Ic()                                          # two blocky pink salt crystals
    for x0, y0, w, h in ((6, 4, 5, 9), (2, 9, 4, 5)):
        i.rect(x0, y0, x0 + w - 1, y0 + h - 1, "#de6498")
        for k in (1, 2):
            i.rect(x0 + k, y0 - k, x0 + w - 1 + k, y0 - k, "#f89ab4")
            i.rect(x0 + w - 1 + k, y0 - k, x0 + w - 1 + k, y0 + h - 1 - k, "#a83e7c")
        i.rect(x0, y0, x0 + w - 1, y0, "#ffd8de")
        i.rect(x0 + 1, y0 + 2, x0 + 1, y0 + h - 2, "#f89ab4")
        i.px(x0 + 1, y0 + 2, "#ffffff")
        if w == 4:                                    # dark seam so the small block stands in front
            i.line(x0 + 2, y0 - 3, x0 + w + 2, y0 - 3, OUT)
            i.line(x0 + w + 2, y0 - 2, x0 + w + 2, y0 + h - 2, OUT)
    return i
icons['rose_salt'] = rose_salt

def sun_glass():
    i = Ic()                                          # a long slanted blade of pale-gold glass and a chip
    for y in range(1, 15):
        left = round(9 - (y - 1) * 0.45) if y < 12 else 4 + (y - 11)
        right = round(11 + (y - 1) * 0.12) if y < 11 else 12 - (y - 10)
        for x in range(left, right + 1):
            i.px(x, y, "#fce690" if x < (left + right) // 2 else "#ecc454" if x < right else "#c49236")
    i.line(9, 4, 6, 11, "#fffadc"); i.px(10, 2, "#ffffff")
    i.rect(12, 12, 13, 14, "#ecc454"); i.px(13, 11, "#fce690"); i.px(12, 12, "#fffadc")
    i.px(3, 3, "#fffadc"); i.px(3, 4, "#fce690")
    return i
icons['sun_glass'] = sun_glass

def star_iron():
    i = Ic()                                          # a dark pitted meteorite with bare-metal glints
    i.ell(8, 9, 6, 5, "#35324e")
    i.ell(7, 7, 4.2, 3.2, "#55546e")
    i.rect(5, 3, 8, 4, "#55546e"); i.rect(5, 4, 7, 4, "#8a8ea8")
    for x, y in ((5, 8), (9, 6), (9, 11)):
        i.rect(x, y, x + 1, y, "#211e34"); i.rect(x, y + 1, x + 1, y + 1, "#8a8ea8")
    i.rect(5, 13, 11, 13, "#211e34")
    i.px(5, 5, "#ffffff"); i.px(4, 6, "#ccd6ea"); i.px(6, 5, "#ccd6ea"); i.px(12, 8, "#ccd6ea")
    return i
icons['star_iron'] = star_iron

def maw_fang():
    i = Ic()                                          # a hooked ivory fang with a plum-dark root
    pts = ((3, 3, 7), (4, 4, 9), (5, 5, 10), (6, 6, 11), (7, 7, 12), (8, 8, 12), (9, 8, 12), (10, 7, 11),
           (11, 6, 10), (12, 5, 8), (13, 3, 6), (14, 2, 3))
    for y, x0, x1 in pts:
        for x in range(x0, x1 + 1):
            if y <= 5:
                i.px(x, y, "#c25a68" if x == x0 else "#682a60" if x < x1 else "#421c50")
            else:
                i.px(x, y, "#fff6d8" if x < x0 + 2 else "#ecd4a8" if x < x1 else "#c49c88")
    i.rect(5, 2, 8, 2, "#943c64")
    return i
icons['maw_fang'] = maw_fang

def hand():
    i = Ic()                                          # bare hands: a tan leather work glove, palm out, denim cuff
    L, M, D, DD = "#f4cf90", "#dca464", "#b07840", "#8a5a30"
    for x0, top in ((3, 3), (6, 2), (9, 3), (12, 5)):  # four fingers, 1px gaps become outline
        i.rect(x0, top, x0 + 1, 8, M)
        i.rect(x0, top, x0, 7, L)
        i.px(x0 + 1, top, L)
    i.rect(3, 8, 13, 12, M)                           # palm
    i.rect(0, 5, 1, 8, M); i.rect(1, 8, 2, 10, M)     # thumb, splayed left
    i.rect(0, 5, 0, 7, L); i.px(1, 5, L)
    i.rect(4, 8, 6, 8, L); i.px(4, 9, L)              # top-left light on the palm
    i.rect(13, 8, 13, 12, D); i.rect(4, 12, 13, 12, D)  # shade right / bottom
    i.line(6, 10, 10, 10, DD); i.px(11, 9, DD)        # palm crease stitch
    i.rect(4, 13, 12, 14, "#4a6a9a")                  # cuff
    i.rect(4, 13, 12, 13, "#6a8cc0"); i.px(4, 13, "#9ab8e0")
    i.p = {(x + 1, y): c for (x, y), c in i.p.items()}  # nudge right so the thumb keeps its outline
    return i
icons['hand'] = hand

def wild_leek():
    i = Ic()                                          # forage: slender white bulb, long green leaves, root hairs
    for x0, x1, top, c, h in ((7, 2, 2, "#3e8a34", "#5aae44"), (8, 8, 0, "#4e9c3c", "#7ac850"), (9, 13, 1, "#3e8a34", "#5aae44")):
        i.line(x0, 8, x1, top, c); i.line(x0 + 1, 8, x1 + 1, top, c)   # 2px-wide strap leaves
        i.line(x0, 8, x1, top, h)
    i.rect(7, 7, 9, 9, "#a8d878"); i.px(7, 7, "#d0eca8")
    i.rect(7, 10, 9, 11, "#eef4e0")
    i.ell(8, 12.5, 2.4, 1.8, "#f6f4ec"); i.rect(9, 12, 10, 13, "#d8d4c4"); i.px(7, 11, "#ffffff"); i.px(7, 12, "#ffffff")
    for x, y in ((6, 15), (8, 15), (10, 15), (7, 15)):
        i.px(x, y, "#c8b890")
    return i
icons['wild_leek'] = wild_leek

def dandelion():
    i = Ic()                                          # forage: puffy yellow head, green stem, jagged leaf
    i.line(8, 8, 8, 14, "#4a8a34"); i.px(9, 9, "#6aac44")
    for x, y in ((3, 14), (4, 13), (5, 13), (5, 12), (6, 12), (6, 11), (7, 12), (7, 13), (4, 14), (5, 14), (6, 14), (7, 14), (3, 12), (5, 11)):
        i.px(x, y, "#5aa040")
    i.px(4, 13, "#7ac458"); i.px(6, 12, "#7ac458")
    for x, y in ((10, 13), (11, 13), (12, 12), (11, 12), (13, 11), (12, 14), (9, 14), (10, 14), (11, 14)):
        i.px(x, y, "#4a8a34")
    i.ell(8, 5, 4.2, 3.6, "#f0b020")
    i.ell(7.5, 4.5, 3, 2.6, "#fcd03c")
    for x, y in ((4, 5), (12, 5), (8, 1), (5, 2), (11, 2), (6, 8), (10, 8)):
        i.px(x, y, "#e09a18")
    i.px(6, 3, "#fff0a0"); i.px(7, 3, "#fff0a0"); i.px(6, 4, "#fff0a0"); i.px(9, 6, "#d88a10"); i.px(10, 5, "#d88a10")
    return i
icons['dandelion'] = dandelion

def wild_berry():
    i = Ic()                                          # forage: two dark purple-black blackberries (bumpy drupelets) + a leaf
    i.line(8, 4, 12, 1, "#5a7a30")
    i.ell(12, 3.5, 2.8, 1.6, "#4a9a3a"); i.px(11, 3, "#7ac458"); i.px(12, 2, "#7ac458"); i.px(13, 4, "#2f7a32")  # leaf
    for cx, cy in ((5, 10), (10, 10)):
        i.ell(cx, cy, 2.7, 3.4, "#2a1032")
        for y in range(cy - 3, cy + 4):
            for x in range(cx - 2, cx + 3):
                if (x, y) in i.p and (x + y) % 2 == 0:
                    i.px(x, y, "#5c2c6c")             # drupelet bumps
        i.px(cx - 1, cy - 2, "#b08ac8"); i.px(cx - 2, cy - 1, "#8a5aa0")
        i.rect(cx - 1, cy - 4, cx + 1, cy - 4, "#5a9a3a"); i.px(cx, cy - 5, "#5a9a3a")   # green calyx
    i.line(5, 5, 8, 4, "#5a7a30"); i.line(10, 5, 8, 4, "#5a7a30")
    return i
icons['wild_berry'] = wild_berry

def elderflower():
    i = Ic()                                          # forage: flat umbrella of tiny cream flowers on green stalks
    for x1, y1 in ((3, 7), (6, 6), (8, 6), (10, 6), (13, 7)):
        i.line(8, 14, x1, y1, "#5a9a3c")
    i.line(8, 14, 8, 9, "#3e7a2c")
    i.ell(8, 5, 6.3, 2.6, "#e8dcae")
    i.ell(8, 4.5, 5.3, 1.8, "#f8f0d0")
    for x, y in ((3, 4), (5, 3), (7, 3), (9, 4), (11, 3), (13, 5), (6, 5), (10, 5), (4, 6), (12, 6), (8, 6)):
        i.px(x, y, "#fff8c0" if (x + y) % 2 else "#d8c888")
    i.px(5, 4, "#ffffff"); i.px(8, 3, "#ffffff"); i.px(12, 4, "#ffffff")
    for x, y in ((6, 4), (10, 4), (4, 5), (12, 5)):
        i.px(x, y, "#e8c850")                         # pollen centres
    return i
icons['elderflower'] = elderflower

def chanterelle():
    i = Ic()                                          # forage: golden-orange funnel mushroom, wavy cap edge
    for y, x0, x1 in ((3, 2, 13), (4, 2, 13), (5, 3, 12), (6, 4, 11), (7, 5, 10), (8, 6, 10), (9, 6, 9), (10, 6, 9), (11, 7, 9), (12, 7, 9), (13, 7, 9)):
        for x in range(x0, x1 + 1):
            i.px(x, y, "#f0a030")
    for x in (2, 5, 8, 11):                           # wavy rim: dips between lobes
        i.px(x + 1, 2, "#f6b840"); i.px(x + 2, 2, "#f6b840")
    i.rect(3, 3, 12, 3, "#ffd070"); i.px(4, 2, "#ffe49a"); i.px(7, 2, "#ffe49a")
    for x0, x1 in ((4, 7), (8, 8), (11, 9)):          # gill ridges running down the funnel
        i.line(x0, 5, x1, 9, "#c87818")
    i.rect(9, 9, 9, 13, "#c87818"); i.px(10, 8, "#c87818")
    i.rect(6, 14, 10, 14, "#7a5a30"); i.px(5, 14, "#6a4a2a")  # a little soil at the foot
    return i
icons['chanterelle'] = chanterelle

def hazelnut():
    i = Ic()                                          # forage: two brown hazelnuts with a pale husk frill
    for cx, cy in ((5.5, 10), (10.5, 9)):
        i.ell(cx, cy, 3.2, 3.4, "#a8682c")
        i.ell(cx - 0.6, cy - 0.6, 2, 2.2, "#c8843c")
        i.px(round(cx) - 1, round(cy) - 2, "#f0c080")
        i.rect(round(cx) - 2, round(cy) + 2, round(cx) + 1, round(cy) + 2, "#7a4a20")
        i.rect(round(cx) - 1, round(cy) + 3, round(cx), round(cy) + 3, "#e8c890")  # pale scar at the base
    for x, y in ((3, 6), (4, 5), (5, 6), (6, 5), (7, 6), (8, 5), (9, 4), (10, 5), (11, 4), (12, 5), (13, 4), (8, 4), (10, 4), (12, 4), (6, 6), (4, 6)):
        i.px(x, y, "#c8c070")                         # husk frill
    for x, y in ((4, 5), (8, 4), (11, 4), (13, 4)):
        i.px(x, y, "#e8e098")
    i.px(10, 3, "#8a9a40"); i.px(9, 3, "#8a9a40")
    return i
icons['hazelnut'] = hazelnut

def winter_root():
    i = Ic()                                          # forage: knobbly pale-tan root with soil dust
    for t in range(12):                               # tapering diagonal body, thick top-left -> thin bottom-right
        cx, cy = 4 + t * 0.8, 4 + t * 0.8
        r = 2.6 - t * 0.2
        i.ell(cx, cy, max(r, 0.6), max(r, 0.6), "#e2cc9a")
    for t in range(10):
        i.px(round(3 + t * 0.8), round(3 + t * 0.8), "#f6e6c0")  # top-left highlight
    for t in range(9):
        i.px(round(6 + t * 0.8), round(5 + t * 0.8), "#b89a68")  # lower-right shade
    for x, y in ((4, 7), (8, 6), (9, 11)):            # knobs
        i.px(x, y, "#d4bc88"); i.px(x - 1 if x < 8 else x + 1, y, "#b89a68")
    for x, y in ((5, 5), (8, 8), (10, 10)):           # growth rings
        i.px(x + 1, y - 1, "#a88a58"); i.px(x - 1, y + 1, "#a88a58")
    i.rect(2, 1, 3, 2, "#7a9a48"); i.px(1, 1, "#5a7a30")    # leaf stub
    for x, y in ((6, 3), (3, 6), (7, 9), (11, 9), (12, 13), (9, 12)):
        i.px(x, y, "#7a5634")                         # soil
    return i
icons['winter_root'] = winter_root

def holly():
    i = Ic()                                          # forage: two spiky glossy dark-green leaves + three red berries
    def leaf(ax, ay, bx, by, w):
        dx, dy = bx - ax, by - ay; L2 = dx * dx + dy * dy
        for y in range(S):
            for x in range(S):
                t = ((x - ax) * dx + (y - ay) * dy) / L2
                if 0 <= t <= 1:
                    px_, py_ = ax + t * dx, ay + t * dy
                    d = ((x - px_) ** 2 + (y - py_) ** 2) ** 0.5
                    half = w * (1 - abs(2 * t - 1) ** 2)
                    if d <= half + 0.3:
                        side = (x - px_) * dy - (y - py_) * dx
                        i.px(x, y, "#2a8040" if side < 0 else "#1a5a2c")
        nx, ny = -dy / L2 ** 0.5, dx / L2 ** 0.5
        for t in (0.25, 0.5, 0.75):                   # spikes poke out of both edges
            half = w * (1 - abs(2 * t - 1) ** 2) + 1.2
            for sgn in (1, -1):
                i.px(round(ax + t * dx + sgn * nx * half), round(ay + t * dy + sgn * ny * half), "#1a5a2c")
        i.line(ax, ay, bx, by, "#103e1e")
        i.px(round(ax + dx * 0.35 - nx), round(ay + dy * 0.35 - ny), "#8ad890")   # gloss
    leaf(1, 2, 8, 9, 2.6)
    leaf(14, 2, 8, 9, 2.6)
    for cx, cy in ((6, 11), (10, 11), (8, 13)):
        i.ell(cx, cy, 1.6, 1.6, "#d42a2a")
        i.px(cx, cy, "#e84a3a"); i.px(cx - 1, cy - 1, "#ffb0a0"); i.px(cx + 1, cy + 1, "#9a1a20")
    return i
icons['holly'] = holly

# Region finds (RegionForage): forest floor, lake shore, sea shore.
def morel():
    i = Ic()
    i.rect(6, 10, 9, 14, "#efe2c0"); i.rect(9, 10, 9, 14, "#c8b48a")
    i.ell(7.5, 6, 3.8, 5.2, "#c8924a")
    for x, y in ((6, 3), (9, 4), (5, 6), (8, 6), (10, 8), (6, 9), (8, 9)):
        i.px(x, y, "#6a4422"); i.px(x + 1, y, "#7a5028")
    i.px(6, 2, "#ecc07a"); i.px(5, 4, "#ecc07a")
    return i
icons['morel'] = morel

def fiddlehead():
    i = Ic()
    for x0, y0, x1, y1 in ((6, 14, 6, 6), (6, 6, 8, 3), (8, 3, 11, 3), (11, 3, 12, 6), (12, 6, 10, 8), (10, 8, 9, 6)):
        i.line(x0, y0, x1, y1, "#8ad048"); i.line(x0 + 1, y0, x1 + 1, y1, "#5a9a30")
    i.line(3, 14, 3, 10, "#6aaa38"); i.line(3, 10, 4, 9, "#8ad048"); i.px(5, 10, "#8ad048")
    i.px(8, 2, "#d8f890"); i.px(6, 8, "#d8f890"); i.px(9, 6, "#d8f890")
    return i
icons['fiddlehead'] = fiddlehead

def bilberry():
    i = Ic()
    i.line(8, 2, 7, 8, "#5a7a30")
    for x, y in ((3, 3), (4, 3), (4, 4), (11, 2), (12, 2), (11, 3), (10, 4)):
        i.px(x, y, "#7ab048")
    for cx, cy in ((5, 8), (10, 7), (7, 12), (12, 11)):
        i.ell(cx, cy, 2.2, 2.2, "#4a58b8")
        i.px(cx - 1, cy - 1, "#c0ccff"); i.px(cx + 1, cy + 1, "#2a3478")
    return i
icons['bilberry'] = bilberry

def wood_sorrel():
    i = Ic()
    i.line(8, 14, 7, 7, "#6a9a3a")
    for cx, cy in ((5, 4), (10, 4), (7.5, 8)):
        i.ell(cx, cy, 2.6, 2.3, "#9ae060")
    i.line(5, 4, 7, 6, "#5a9a38"); i.line(10, 4, 8, 6, "#5a9a38"); i.line(7, 8, 7, 7, "#5a9a38")
    i.ell(12, 10, 1.6, 1.6, "#ffffff"); i.px(12, 10, "#f0c838"); i.line(12, 12, 9, 14, "#6a9a3a")
    return i
icons['wood_sorrel'] = wood_sorrel

def porcini():
    i = Ic()
    i.ell(7.5, 11, 3.2, 3.4, "#f0e4c4"); i.rect(10, 10, 10, 12, "#c8b48c")
    i.ell(7.5, 6, 6.4, 3.6, "#a05a24")
    i.rect(2, 8, 13, 8, "#e8d8a8")
    i.ell(6, 4.5, 2.6, 1.3, "#c87c38"); i.px(5, 4, "#f0b470"); i.px(4, 5, "#f0b470")
    return i
icons['porcini'] = porcini

def pine_nut():
    i = Ic()
    for cx, cy in ((5, 6), (10, 8), (6, 11)):
        i.ell(cx, cy, 2.1, 2.8, "#e8c88a")
        i.px(cx - 1, cy - 1, "#fff0c8"); i.px(cx, cy - 3, "#8a5a2a"); i.px(cx + 1, cy + 2, "#b08850")
    i.line(10, 2, 14, 4, "#3a7a3a"); i.line(10, 2, 13, 1, "#4a9a48")
    return i
icons['pine_nut'] = pine_nut

def velvet_shank():
    i = Ic()
    for cx, cy, r in ((5, 6, 3.4), (11, 8, 2.8)):
        i.line(int(cx), int(cy), 8, 14, "#8a5220")
        i.line(int(cx) + 1, int(cy), 9, 14, "#6a3c18")
        i.ell(cx, cy, r, r * 0.62, "#f09a28")
        i.px(int(cx) - 1, int(cy) - 1, "#ffe090"); i.px(int(cx) - 2, int(cy), "#ffc850")
    return i
icons['velvet_shank'] = velvet_shank

def pine_resin():
    i = Ic()
    i.ell(8, 10, 4.6, 4.2, "#e89018")
    for y, w in ((3, 0), (4, 0), (5, 1), (6, 2)):
        i.rect(8 - w, y, 8 + w, y, "#f0a828")
    i.ell(7, 9, 2.2, 2.4, "#ffc848"); i.px(6, 8, "#fff4c0"); i.px(6, 9, "#fff4c0"); i.px(10, 12, "#a85808")
    return i
icons['pine_resin'] = pine_resin

def watercress():
    i = Ic()
    for x0, y0 in ((4, 5), (8, 3), (12, 6)):
        i.line(8, 14, x0, y0, "#8ab868")
    for cx, cy in ((4, 4), (8, 3), (12, 5), (5, 8), (11, 9)):
        i.ell(cx, cy, 2.2, 1.9, "#48b050")
        i.px(cx - 1, cy - 1, "#a8f090")
    return i
icons['watercress'] = watercress

def mussel():
    i = Ic()
    for k in range(11):
        t = k / 10.0
        i.ell(4 + 8 * t, 12 - 8 * t, 1.4 + 2.4 * math.sin(t * 2.4), 1.4 + 2.4 * math.sin(t * 2.4), "#34406a")
    i.line(4, 10, 10, 4, "#7a90d0"); i.line(6, 8, 9, 5, "#b8c8f8"); i.line(6, 12, 11, 7, "#1c2444")
    return i
icons['mussel'] = mussel

def water_mint():
    i = Ic()
    i.line(8, 14, 8, 6, "#5a8a48")
    for cx, cy in ((5, 11), (11, 10), (5, 7), (11, 6)):
        i.ell(cx, cy, 2.4, 1.7, "#60c080")
        i.line(cx - 1, cy, cx + 1, cy, "#2a8050")
    i.ell(8, 3.5, 2.2, 2.0, "#c890e0"); i.px(7, 3, "#f0d0ff"); i.px(9, 4, "#9060b0")
    return i
icons['water_mint'] = water_mint

def water_chestnut():
    i = Ic()
    i.ell(8, 10, 5.4, 3.8, "#7a3a2a")
    i.rect(6, 6, 10, 6, "#7a3a2a"); i.rect(7, 5, 9, 5, "#7a3a2a")
    i.line(3, 8, 2, 5, "#8a4a32"); i.line(13, 8, 14, 5, "#8a4a32"); i.line(8, 4, 9, 1, "#9ac060")
    i.px(10, 1, "#c0e080"); i.ell(6, 9, 1.8, 1.2, "#b86a48"); i.px(5, 8, "#f0b890")
    i.line(4, 11, 12, 11, "#4a2018")
    return i
icons['water_chestnut'] = water_chestnut

def driftwood():
    i = Ic()
    for d, c in ((-1, "#e8dcc4"), (0, "#c8b498"), (1, "#c8b498"), (2, "#8a7660")):
        i.line(2, 11 + d, 13, 6 + d, c)
    i.line(6, 8, 5, 3, "#d8c8ac"); i.line(7, 8, 6, 4, "#a89478")
    i.line(10, 8, 13, 12, "#a89478")
    i.px(2, 11, "#7a6650"); i.px(2, 12, "#7a6650"); i.px(9, 9, "#6a5640")
    return i
icons['driftwood'] = driftwood

def samphire():
    i = Ic()
    for pts in (((8, 14), (8, 9), (8, 3)), ((8, 12), (4, 9), (3, 4)), ((8, 11), (12, 8), (13, 3))):
        for a, b in zip(pts, pts[1:]):
            i.line(a[0], a[1], b[0], b[1], "#78b838")
            i.line(a[0] + 1, a[1], b[0] + 1, b[1], "#4a8a28")
    for x, y in ((8, 3), (3, 4), (13, 3), (8, 7), (4, 8), (12, 7)):
        i.px(x, y, "#d8f888")
    return i
icons['samphire'] = samphire

def cockle():
    i = Ic()
    i.ell(7.5, 9, 6, 4.8, "#f0d8b8")
    i.rect(6, 3, 9, 4, "#f0d8b8")
    for x in (2, 5, 8, 11, 13):
        i.line(7, 3, x, 12, "#c08860")
    i.px(5, 6, "#ffffff"); i.px(4, 8, "#ffffff"); i.rect(5, 14, 10, 14, "#a87048")
    return i
icons['cockle'] = cockle

def bowl(broth, broth_l, extra):
    def f():
        i = Ic()                                      # a deep wooden bowl with steam
        i.ell(8, 9.5, 6.6, 5, "#a8682c"); i.p = {(x, y): c for (x, y), c in i.p.items() if y >= 9}
        i.rect(4, 14, 11, 14, "#7a4418"); i.line(3, 11, 6, 13, "#d0944c")
        i.ell(8, 8.5, 6.6, 2.6, "#d0944c")            # rim
        i.ell(8, 8.5, 5.2, 1.8, broth)
        i.px(5, 8, broth_l); i.px(6, 8, broth_l)
        extra(i)
        return i
    return f
icons['leek_soup'] = bowl("#8cc850", "#c8ec90", lambda i: (i.px(8, 8, "#f6f4ec"), i.px(9, 9, "#f6f4ec"), i.px(10, 8, "#fcd03c"), i.line(6, 5, 7, 3, "#f4f4f4"), i.line(10, 4, 9, 2, "#f4f4f4")))
icons['shore_chowder'] = bowl("#f0e4c0", "#fff8e0", lambda i: (i.ell(6, 7.5, 1.6, 1.2, "#34406a"), i.ell(10, 8, 1.6, 1.2, "#34406a"), i.px(6, 7, "#7a90d0"), i.px(8, 9, "#58a030"), i.line(8, 7, 9, 5, "#58a030")))
icons['winter_hotpot'] = bowl("#b8501c", "#e88838", lambda i: (i.ell(6, 7.5, 1.7, 1.2, "#f0d8a0"), i.ell(10.5, 7.5, 2.0, 1.4, "#f8a830"), i.px(10, 7, "#ffe090"), i.px(8, 9, "#f0d8a0"), i.line(8, 5, 7, 3, "#f4f4f4"), i.px(8, 2, "#f4f4f4")))

def berry_fool():
    i = Ic()                                          # a glass of cream swirled with blackberry
    i.rect(4, 5, 11, 9, "#f4e8f0"); i.rect(5, 10, 10, 10, "#d8b8d8"); i.rect(7, 11, 8, 13, "#c0d8e8"); i.rect(5, 14, 10, 14, "#c0d8e8")
    i.line(4, 8, 11, 6, "#8a3a80"); i.line(4, 9, 11, 7, "#b060a0")
    i.ell(7, 3.5, 2, 1.8, "#3c1a48"); i.px(6, 3, "#b08ac8"); i.ell(10, 4, 1.5, 1.3, "#3c1a48")
    i.px(4, 5, "#ffffff"); i.px(4, 6, "#ffffff"); i.px(12, 2, "#7ac458"); i.px(11, 3, "#4a9a3a")
    return i
icons['berry_fool'] = berry_fool

def morel_omelette():
    i = dish("#f8c838", "#fff098")()                  # folded omelette with a morel on top
    i.ell(8, 8.5, 5.2, 2.4, "#f8c838"); i.line(4, 8, 8, 7, "#fff098"); i.line(4, 10, 12, 10, "#c88818")
    i.ell(9, 5, 2.0, 2.8, "#8a5a34"); i.px(8, 4, "#4a2c18"); i.px(10, 5, "#4a2c18"); i.px(9, 6, "#4a2c18"); i.px(9, 3, "#c89a68")
    i.px(6, 9, "#4a9a3a"); i.px(11, 9, "#4a9a3a")
    return i
icons['morel_omelette'] = morel_omelette

def mushroom_skillet():
    i = Ic()                                          # black iron pan of golden chanterelles
    i.ell(6.5, 10, 6, 4.2, "#4a4a56"); i.ell(6.5, 9.5, 4.8, 3, "#24242c")
    i.line(11, 8, 15, 4, "#7a4418"); i.line(12, 8, 15, 5, "#a8682c")
    for x, y in ((4, 9), (8, 8), (7, 11)):
        i.ell(x, y, 1.9, 1.3, "#f8a820"); i.px(x - 1, y - 1, "#ffe070")
    i.px(10, 10, "#c88a50"); i.px(5, 11, "#c88a50"); i.px(6, 7, "#5ab04a")
    return i
icons['mushroom_skillet'] = mushroom_skillet

NEW_IDS = ['scarecrow', 'franchise_deed', 'slime_gel', 'crab_shell', 'copper_vest', 'iron_vest', 'engine_kit', 'grip_tyres', 'bumper_guard', 'lockpick_set', 'snare', 'leather', 'jerky', 'snare_bait', 'leather_vest', 'arrow', 'shell', 'sea_glass', 'pearl', 'kelp', 'sword', 'spear', 'fake_plates', 'moon_regolith', 'lunar_ice', 'ilmenite', 'rose_salt', 'sun_glass', 'star_iron', 'maw_fang', 'hand', 'wild_leek', 'dandelion', 'wild_berry', 'elderflower', 'chanterelle', 'hazelnut', 'winter_root', 'holly', 'morel', 'fiddlehead', 'bilberry', 'wood_sorrel', 'porcini', 'pine_nut', 'velvet_shank', 'pine_resin', 'watercress', 'mussel', 'water_mint', 'water_chestnut', 'driftwood', 'samphire', 'cockle']  # appended after the last old icon, in this order

def is_variant(k, keys):
    """Quality variant ("turnip_gold") of another item. Ids like "pickaxe_gold" have no base item, so they get their own icon."""
    return k.endswith(('_silver', '_gold')) and k.rsplit("_", 1)[0] in keys

def main():
    keys = list(json.load(open(os.path.join(ROOT, "data", "items.json"))).keys())
    old_map = json.load(open(os.path.join(ROOT, "data", "item_icons.json")))
    old_img = Image.open(os.path.join(ROOT, "assets", "sprites", "items.png")).convert("RGBA")
    OLD = {k: old_img.crop((v * S, 0, v * S + S, S)) for k, v in old_map.items()}
    frames = [k for k in keys if not is_variant(k, keys)]
    for k in NEW_IDS:
        if k not in frames:
            frames.append(k)
    idx = {}
    nxt = max([v for k, v in old_map.items() if not is_variant(k, keys)] + [-1]) + 1
    for k in frames:  # stable: ids keep their old index, new ids take the next free one
        if k in old_map:
            idx[k] = old_map[k]
        else:
            idx[k] = nxt; nxt += 1
    strip = Image.new("RGBA", (S * nxt, S), (0, 0, 0, 0))
    mapping = {}
    for k in frames:
        n = idx[k]
        if k in icons:
            strip.paste(icons[k]().image(GLOW.get(k)), (n * S, 0))
        elif k in OLD:  # icons made earlier by a one-off script: keep their pixels
            strip.paste(OLD[k], (n * S, 0))
        mapping[k] = n
    for k in keys:  # quality variants reuse the base icon (the rarity border shows the quality)
        if is_variant(k, keys):
            mapping[k] = mapping[k.rsplit("_", 1)[0]]
    order = [k for k in keys] + [k for k in frames if k not in keys]
    mapping = {k: mapping[k] for k in order}
    strip.save(os.path.join(ROOT, "assets", "sprites", "items.png"))
    with open(os.path.join(ROOT, "data", "item_icons.json"), "w") as f:
        json.dump(mapping, f, indent=1)
        f.write("\n")
    # preview
    bg = Image.new("RGBA", strip.size, (70, 150, 70, 255))
    bg.alpha_composite(strip)
    bg.resize((strip.width * 6, strip.height * 6), Image.NEAREST).save("/tmp/items_preview.png")
    print("wrote items.png + item_icons.json,", len(keys), "frames")

if __name__ == "__main__":
    main()
