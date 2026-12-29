# SPDX-License-Identifier: GPL-2.0-or-later
"""The painted signs: eight advertising boards of businesses that do not
exist, and what is written at the kiosks. All of them are on one picture,
godot/art/models/stands/signs.webp.
"""

import os
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
sys.path.insert(0, os.path.join(ROOT, "blender", "stands"))
import texture_kit as kit  # noqa: E402
from letters import arc, write  # noqa: E402

W, H = 2048, 1024
AW, AH = 1024, 154


def _box(x, y, w, h, inset=1.5):
    return ((x + inset) / W, (y + inset) / H, (x + w - inset) / W, (y + h - inset) / H)


def advert_box(number):
    """Where a board is on the picture: left, top, right, bottom."""
    return _box(number % 2 * AW, number // 2 * AH, AW, AH)


PLACES = {"tea": (0, 624, 448, 192), "snacks": (448, 624, 640, 184), "edge": (0, 832, 1216, 88),
          "slate": (1248, 624, 256, 384), "lost": (1512, 628, 176, 256),
          "rain": (1692, 628, 176, 256), "buns": (1868, 628, 176, 256), "studs": (1512, 892, 532, 124)}
BOXES = {name: _box(*place) for name, place in PLACES.items()}


class Canvas:
    """A picture that is painted on in pixels, y downwards. Colours are written
    as in a hex code."""

    def __init__(self, w, h, ground):
        self.w, self.h = w, h
        self.picture = np.tile(kit.colour(ground), (h, w, 1))

    def fill(self, distance, colour, corner=(0, 0), strength=1.0):
        """Paints where `distance` (in pixels, from `corner` on) is below 0."""
        h, w = distance.shape
        x, y = corner
        a = (np.clip(0.5 - distance, 0, 1) * strength)[..., None]
        part = self.picture[y:y + h, x:x + w]
        part += (kit.colour(colour) - part) * a

    def spots(self, points, reach):
        """The pixels around some points, and their corner."""
        p = np.asarray(points, float)
        x0, y0 = np.maximum(np.floor(p.min(0) - reach), 0).astype(int)
        x1, y1 = np.ceil(p.max(0) + reach).astype(int)
        x1, y1 = min(x1, self.w), min(y1, self.h)
        if x1 <= x0 or y1 <= y0:
            return None
        y, x = np.mgrid[y0:y1, x0:x1] + 0.5
        return x, y, (x0, y0)

    def stroke(self, points, brush, colour, power=2.0, strength=1.0):
        """A line of a brush that is (across, down) pixels wide; the higher its
        `power`, the squarer it is."""
        bx, by = (brush, brush) if np.isscalar(brush) else brush
        bx, by = bx / 2, by / 2
        got = self.spots(points, max(bx, by) + 2)
        if got is None:
            return
        x, y, corner = got
        x, y = x / bx, y / by
        best = np.full(x.shape, 1e9)
        p = np.asarray(points, float) / (bx, by)
        for a, b in zip(p[:-1], p[1:]):
            d = b - a
            t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1]) / (d @ d + 1e-9), 0, 1)
            u, v = np.abs(x - a[0] - t * d[0]), np.abs(y - a[1] - t * d[1])
            best = np.minimum(best, (u ** power + v ** power) ** (1 / power))
        self.fill((best - 1) * min(bx, by), colour, corner, strength)

    def shape(self, points, colour, strength=1.0):
        """A filled outline."""
        got = self.spots(points, 2)
        if got is None:
            return
        x, y, corner = got
        p = np.asarray(points, float)
        inside = np.zeros(x.shape, bool)
        best = np.full(x.shape, 1e9)
        for a, b in zip(p, np.roll(p, -1, 0)):
            d = b - a
            t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1]) / (d @ d + 1e-9), 0, 1)
            best = np.minimum(best, np.hypot(x - a[0] - t * d[0], y - a[1] - t * d[1]))
            if a[1] != b[1]:
                crosses = (a[1] > y) != (b[1] > y)
                inside ^= crosses & (x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0])
        self.fill(np.where(inside, -best, best), colour, corner, strength)

    def oval(self, cx, cy, rx, ry, colour, strength=1.0):
        self.shape([(cx + rx * np.cos(a), cy + ry * np.sin(a))
                    for a in np.linspace(0, 2 * np.pi, 40, endpoint=False)], colour, strength)

    def box(self, x0, y0, x1, y1, colour, strength=1.0):
        self.shape([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], colour, strength)

    def frame(self, inset, wide, colour):
        a, b = inset, inset + wide
        for box in ((a, a, self.w - a, b), (a, self.h - b, self.w - a, self.h - a),
                    (a, a, b, self.h - a), (self.w - b, a, self.w - a, self.h - a)):
            self.box(*box, colour)

    def text(self, words, x, foot, height, brush, colour, wide=1.0, gap=0.0, slant=0.0, power=2.6,
             shadow=None, bounce=None, fit=None, flat=1.0):
        """Words from x on, standing on `foot`. With `fit` they are drawn in or
        out to be that long. `shadow` = (colour, across, down). `flat` is the
        brush down to the brush across."""
        strokes, long = write(words, height, brush, wide, gap, slant, bounce)
        if fit:
            for _ in range(6):
                wide *= (fit / long) ** 1.25
                strokes, long = write(words, height, brush, wide, gap, slant, bounce)
        for paint, dx, dy in ([shadow] if shadow else []) + [(colour, 0, 0)]:
            for q in strokes:
                self.stroke(np.stack([x + dx + q[:, 0], foot + dy - q[:, 1]], -1),
                            (brush, brush * flat), paint, power)
        return long

    def aged(self, seed, wear=0.5, bare="b59a72"):
        """Sun, rain and footballs: uneven paint, and chips along the edges."""
        shape = (self.h, self.w)
        cloud = kit.clouds(shape, 160, seed, 1.7) - 0.5
        brush = kit.clouds(shape, 22, seed + 1, 1.2, stretch=(1.0, 14.0)) - 0.5
        self.picture *= (1.0 + cloud * 0.22 + brush * 0.10)[..., None]
        y, x = np.mgrid[0:self.h, 0:self.w] + 0.5
        edge = np.minimum(np.minimum(x, self.w - x), np.minimum(y, self.h - y))
        chips = kit.clouds(shape, 26, seed + 2, 1.35, stretch=(1.0, 2.0))
        bound = 0.90 - 0.24 * wear * np.exp(-edge / 8.0) - 0.05 * wear
        gone = kit.smoothstep(bound, bound + 0.02, chips)
        self.picture += (kit.colour(bare) * (0.75 + 0.5 * chips[..., None]) - self.picture) \
            * (gone * 0.9)[..., None]
        # Splashes of mud from below.
        mud = kit.smoothstep(0.60, 0.75, kit.clouds(shape, 14, seed + 3, 1.0)) \
            * np.exp(-(self.h - y) / 26.0) * 0.6 * wear
        self.picture += (kit.colour("6d5a43") - self.picture) * mud[..., None]
        return self


def _circle(cx, cy, r, a0=0, a1=360, steps=40, squash=1.0):
    return [(cx + r * np.cos(t), cy - r * squash * np.sin(t))
            for t in np.radians(np.linspace(a0, a1, steps))]


# --- the eight boards ------------------------------------------------------------------

def umbrellas():
    c = Canvas(AW, AH, "2d5872")
    for i in range(46):
        x, y = (i * 97.3) % AW, (i * 53.7) % AH
        c.stroke([(x, y), (x - 4, y + 13)], 2.6, "6f9bb0", strength=0.8)
    cx, cy = 108, 88
    c.shape(_circle(cx, cy, 74, 0, 180, 40, 0.92), "e8b23a")
    for k in range(5):
        c.oval(cx - 59 + 29.6 * k, cy + 2, 14.8, 11, "2d5872")
    for x in (-44.4, -14.8, 14.8, 44.4):
        c.stroke([(cx, cy - 66)] + [(cx + x * t ** 0.6, cy - 66 + 60 * t ** 1.4)
                                    for t in np.linspace(0.05, 1, 9)], 2.2, "8a571c")
    c.stroke([(cx, cy - 74), (cx, cy + 40)] + [(cx + 11 - 11 * np.cos(a), cy + 40 + 12 * np.sin(a))
                                               for a in np.linspace(0, np.pi, 9)], 5.5, "f1e7d0")
    c.text("PUDDLE & SONS", 214, 94, 74, 14.5, "f1e7d0", fit=600, shadow=("16344a", 4, 4))
    c.text("UMBRELLAS", 214, 138, 32, 7.4, "e8b23a", fit=262)
    c.text("FOR HEADS OF ANY SIZE", 500, 136, 23, 5.0, "9cc0cf", fit=314)
    c.text("MENDED", 852, 66, 30, 6.4, "f1e7d0", fit=140)
    c.text("WHILE IT", 852, 100, 24, 5.2, "9cc0cf", fit=140)
    c.text("RAINS", 852, 136, 30, 6.4, "f1e7d0", fit=140)
    return c.aged(101)


def wool():
    c = Canvas(AW, AH, "ead9bb")
    c.box(0, 0, AW, 12, "b2405a")
    c.box(0, AH - 12, AW, AH, "b2405a")
    cx, cy, r = 926, 80, 56
    # The thread runs from the ball under all of the words and is a knot there.
    line = [(cx - 40, cy + 44), (840, 130)] + [(x, 131 + 3.5 * np.sin(x * 0.045)) for x in
                                               range(820, 70, -14)]
    line += [(62, 118), (52, 100), (66, 90), (80, 102), (66, 116), (48, 126), (28, 118)]
    c.stroke(line, 5.0, "b2405a")
    c.oval(cx, cy, r, r, "b2405a")
    for k, turn in enumerate((20, 80, 140)):
        a = np.radians(turn)
        for j in range(-3, 4):
            pts = []
            for t in np.linspace(-1, 1, 14):
                u, v = t * np.sqrt(max(0, 1 - (j / 4.2) ** 2)), j / 4.2 + 0.18 * (1 - t * t)
                if u * u + v * v < 0.98 and (k == 0 or (u * (1, -1)[k - 1] > 0.15)):
                    pts.append((cx + r * (u * np.cos(a) - v * np.sin(a)),
                                cy + r * (u * np.sin(a) + v * np.cos(a))))
            if len(pts) > 1:
                c.stroke(pts, 3.0, ("d98094", "8c2b43", "e2a0ac")[k])
    for x in (-1, 1):
        c.stroke([(cx - x * 62, cy - 62), (cx + x * 30, cy + 30)], 5, "7a5638")
        c.oval(cx - x * 62, cy - 62, 6, 6, "7a5638")
    c.text("TANGLE", 38, 102, 76, 17, "3a4f63", fit=430, power=2.0)
    c.text("WOOL SHOP", 500, 102, 50, 10.5, "b2405a", fit=336, power=2.0)
    c.text("WE KNOW WHERE IT ENDS", 503, 44, 17, 3.6, "3a4f63", fit=330, wide=1.2)
    return c.aged(111)


def bakery():
    c = Canvas(AW, AH, "d9812f")
    cx, cy = 130, 140
    for k in range(13):
        a, b = np.radians(180 * k / 13 + 3), np.radians(180 * (k + 0.55) / 13 + 3)
        c.shape([(cx, cy), (cx + 1100 * np.cos(a), cy - 1100 * np.sin(a)),
                 (cx + 1100 * np.cos(b), cy - 1100 * np.sin(b))], "e29a43")
    c.shape(_circle(cx, cy - 6, 92, 0, 180, 40, 0.86) + [(cx - 86, cy + 4), (cx + 86, cy + 4)], "7d4119")
    c.shape(_circle(cx, cy - 6, 84, 0, 180, 40, 0.84), "b66a2a")
    c.shape(_circle(cx - 8, cy - 26, 58, 8, 172, 30, 0.72), "cd8a43")
    for a in (52, 90, 128):
        r = np.radians(a)
        q = np.array((cx + 52 * np.cos(r), cy - 14 - 46 * np.sin(r)))
        c.stroke([q + (-13, 7), q + (0, -3), q + (13, 7)], 6, "f3e3c0")
    c.box(0, 143, AW, AH, "5b3016")
    c.text("THE EARLY BUN", 262, 104, 82, 17, "fbeed2", fit=560, power=3.4,
           shadow=("7d3d12", 5, 4))
    c.text("BAKERY", 262, 137, 25, 6.4, "5b3016", fit=190)
    c.text("NEVER A LATE ONE", 480, 136, 21, 4.8, "7a3a12", fit=342)
    c.oval(918, 72, 76, 62, "5b3016")
    c.oval(918, 72, 70, 56, "f3e3c0")
    c.text("HOT AT", 872, 66, 27, 6, "5b3016", fit=92)
    c.text("SIX", 878, 110, 38, 9, "b1441f", fit=82)
    return c.aged(121)


def bicycles():
    c = Canvas(AW, AH, "e9e4d2")
    c.box(0, 0, 250, AH, "2f6b4b")
    c.shape([(250, 0), (286, 0), (250, AH)], "2f6b4b")
    # A bicycle with one wheel that is no longer round.
    hub1, hub2, r = np.array((70, 100)), np.array((184, 100)), 38
    c.stroke(_circle(*hub1, r), 6, "e9e4d2")
    c.stroke([(hub2[0] + (r + 5 * np.sin(4 * a)) * np.cos(a), hub2[1] + (r + 5 * np.sin(4 * a)) * np.sin(a))
              for a in np.linspace(0, 2 * np.pi, 60)], 6, "e9e4d2")
    for a in np.linspace(0, np.pi, 6)[:-1]:
        d = np.array((np.cos(a), np.sin(a))) * (r - 2)
        c.stroke([hub1 - d, hub1 + d], 1.5, "9cc0a8")
        c.stroke([hub2 - d, hub2 + d], 1.5, "9cc0a8")
    crank, seat, head = np.array((118, 102)), np.array((101, 48)), np.array((164, 46))
    for p, q in ((hub1, crank), (hub1, seat + (3, 10)), (crank, seat), (seat + (3, 10), head),
                 (crank, head + (3, 10)), (head - (3, 12), hub2)):
        c.stroke([p, q], 5.5, "e0a72e")
    c.stroke([seat + (-13, -4), seat + (13, -4)], 8, "e9e4d2")
    c.stroke([head + (-4, -12), head + (12, -18), head + (20, -10)], 5, "e9e4d2")
    c.text("WOBBLE", 304, 106, 84, 20, "c2442c", fit=440, power=2.4,
           bounce=lambda i: ((-1) ** i * 5.0, (-1) ** i * 0.09), shadow=("e0a72e", 5, 4))
    c.text("BICYCLES", 774, 78, 44, 9.5, "2f6b4b", fit=222)
    c.text("STRAIGHTENED", 774, 107, 18, 3.8, "2f6b4b", fit=222)
    c.text("WHILE YOU WAIT", 774, 132, 18, 3.8, "2f6b4b", fit=222)
    return c.aged(131)


def plumbing():
    c = Canvas(AW, AH, "1f6a70")
    # A pipe all the way round, with a tap at its end that still drips.
    pipe = [(142, 70), (142, 24), (152, 14), (1000, 14), (1010, 24), (1010, 130), (1000, 140),
            (250, 140)]
    for wide, colour in ((17, "0f3f45"), (13, "c07a4a"), (4, "e0a878")):
        c.stroke(pipe, wide, colour)
    for x in (330, 560, 790):
        c.box(x - 8, 4, x + 8, 24, "8f5530")
    c.box(240, 128, 256, 152, "8f5530")
    c.stroke([(142, 70), (100, 70), (66, 70), (58, 78), (58, 96)], 22, "0f3f45")
    c.stroke([(142, 70), (100, 70), (66, 70), (58, 78), (58, 96)], 17, "d9c07a")
    c.box(92, 36, 108, 64, "d9c07a")
    c.stroke([(74, 34), (126, 34)], 13, "c2442c")
    c.oval(58, 126, 7, 9, "a9d8e0")
    c.shape([(52, 123), (58, 107), (64, 123)], "a9d8e0")
    c.text("GRUMBLE", 184, 96, 66, 16, "f0e6c8", fit=410, power=5.0, shadow=("0f3f45", 4, 4))
    c.text("PLUMBING", 616, 96, 66, 10, "d9c07a", fit=360, power=5.0)
    c.text("DAY AND NIGHT - WE HEAR YOUR PIPES", 184, 123, 17, 3.6, "bfe0dc", fit=792)
    return c.aged(141)


def locksmith():
    c = Canvas(AW, AH, "23294a")
    c.frame(7, 4, "c9a04a")
    # A key as long as a third of the board.
    c.stroke([(120, 77), (344, 77)], 17, "c9a04a")
    c.stroke([(120, 73), (344, 73)], 4, "ecd38d")
    c.oval(82, 77, 50, 46, "c9a04a")
    for a in (90, 210, 330):
        r = np.radians(a)
        c.oval(82 + 24 * np.cos(r), 77 - 21 * np.sin(r), 12, 11, "23294a")
    for x, d in ((262, 34), (290, 24), (318, 40)):
        c.box(x - 9, 80, x + 9, 80 + d, "c9a04a")
    c.oval(344, 77, 11, 11, "c9a04a")
    c.text("THE SPARE KEY", 384, 88, 62, 12, "f2e8cf", fit=610, slant=0.0, power=2.2, flat=0.62)
    c.text("LOCKSMITH", 384, 128, 28, 6.4, "c9a04a", fit=220)
    c.text("IT WAS UNDER THE FLOWER POT", 624, 126, 21, 4.4, "9fa8cc", fit=370)
    return c.aged(151)


def removals():
    c = Canvas(AW, AH, "e7d9a6")
    c.box(0, 122, AW, AH, "7d9150")
    c.stroke([(0, 122), (AW, 122)], 4, "56703a")
    # A tortoise that carries a house for its shell.
    x, y = 862, 116
    for dx in (-54, 42):
        c.stroke([(x + dx, y - 14), (x + dx - 4, y + 4)], 22, "5f7d3c")
        c.stroke([(x + dx - 12, y + 9), (x + dx + 8, y + 9)], 7, "4b652f")
    c.stroke([(x - 66, y - 18), (x - 92, y - 34), (x - 104, y - 42)], 20, "6d8c45")
    c.oval(x - 110, y - 48, 21, 16, "6d8c45")
    c.oval(x - 117, y - 53, 3.6, 4.2, "20261a")
    c.stroke([(x - 126, y - 41), (x - 112, y - 38)], 2.6, "3c5224")
    c.stroke([(x + 60, y - 12), (x + 84, y - 2)], 9, "6d8c45")
    c.box(x - 70, y - 72, x + 62, y - 8, "b5523a")
    c.shape([(x - 82, y - 70), (x - 46, y - 108), (x + 38, y - 108), (x + 74, y - 70)], "6b3626")
    c.box(x + 20, y - 113, x + 36, y - 92, "8a4732")
    for dx in (-54, 24):
        c.box(x + dx, y - 58, x + dx + 26, y - 32, "f3ecd0")
        c.box(x + dx + 11.5, y - 58, x + dx + 14.5, y - 32, "6b3626")
        c.box(x + dx, y - 46.5, x + dx + 26, y - 43.5, "6b3626")
    c.box(x - 16, y - 50, x + 10, y - 8, "2f5b52")
    for k in range(6):
        c.oval(720 - k * 13, 110 - (k % 2) * 3, 3, 2, "a58b5a")
    c.text("TORTOISE", 34, 92, 72, 17.5, "2f5b52", fit=440, power=2.8)
    c.text("REMOVALS", 492, 60, 30, 6.8, "b5523a", fit=206)
    c.text("WE GET", 492, 92, 24, 5, "3c3a2a", fit=100)
    c.text("THERE", 608, 92, 24, 5, "3c3a2a", fit=90)
    c.text("NO HOUSE TOO SMALL - NO HILL TOO LONG", 36, 144, 17, 3.7, "f3ecd0", fit=690)
    return c.aged(161)


def paints():
    c = Canvas(AW, AH, "efe8da")
    colours = ["c2442c", "d9812f", "e0b13a", "5f9048", "2f7f86", "33548c", "7a4a80"]
    rng = np.random.default_rng(8)
    x = 0.0
    k = 0
    while x < AW:
        wide = rng.uniform(26, 58)
        long = rng.uniform(12, 34) if 200 < x < 1000 else rng.uniform(24, 70)
        colour = colours[k % 7]
        c.box(x, 0, x + wide + 1, long, colour)
        c.oval(x + wide / 2, long, wide / 2, wide / 2 * 0.8, colour)
        if rng.random() < 0.4 and not 200 < x < 1000:
            c.oval(x + wide / 2, long + wide * 0.75, 5, 7, colour)
        x += wide
        k += 1
    # A brush and what it has just painted.
    c.stroke([(22, 118), (60, 126), (104, 112), (150, 122)], 24, "33548c")
    c.shape([(136, 104), (176, 92), (184, 122), (150, 140)], "caa86a")
    c.shape([(172, 90), (192, 84), (200, 120), (184, 126)], "8b8f94")
    c.stroke([(196, 102), (236, 88)], 13, "8a4b2a")
    c.text("DRIP & DAUB", 262, 112, 66, 15.5, "2b3140", fit=460, slant=0.16, power=2.0, flat=0.8)
    c.text("PAINTS", 752, 112, 66, 15.5, "c2442c", fit=246, slant=0.16, power=2.0, flat=0.8)
    c.text("NEARLY DRY SINCE TUESDAY", 262, 142, 20, 4.2, "2f7f86", fit=736)
    return c.aged(171)


# --- at the kiosks -----------------------------------------------------------------------

def tea_card(w, h):
    """The side of a box, and a fat brush."""
    c = Canvas(w, h, "b8946a")
    ribs = np.arange(w) % 8 < 3
    c.picture *= np.where(ribs, 0.965, 1.0)[None, :, None]
    c.text("TEA", 40, 150, 122, 27, "7a2418", fit=230, power=2.0,
           bounce=lambda i: ((0, 6, -3)[i], (0.05, -0.04, 0.06)[i]))
    # A cup with steam.
    c.shape([(312, 78), (404, 78), (392, 146), (324, 146)], "7a2418")
    c.stroke(_circle(404, 106, 18, -80, 80, 12), 8, "7a2418")
    for x in (334, 358, 382):
        c.stroke([(x + 5 * np.sin(t * 5), 64 - 34 * t) for t in np.linspace(0, 1, 10)], 5, "7a2418")
    return c.aged(181, 0.4, "8f7048")


def snacks(w, h):
    c = Canvas(w, h, "e9dfc4")
    c.frame(8, 5, "9c3a28")
    c.text("TEA", 34, 92, 66, 16, "9c3a28", fit=170, power=2.6)
    c.text("CHIPS", 236, 92, 66, 16, "2f5b52", fit=250, power=2.6)
    c.text("BUNS", 34, 160, 50, 12, "c07a2c", fit=170, power=2.6)
    c.text("IF THERE ARE ANY", 236, 156, 30, 6.4, "4a4236", fit=250)
    # A bag of chips.
    for i, x in enumerate((520, 536, 552, 568, 584, 600)):
        c.box(x, 40 + 9 * (i * 5 % 3), x + 11, 100, ("e6b64a", "d9a236")[i % 2])
    c.shape([(510, 84), (620, 84), (606, 160), (524, 160)], "9c3a28")
    for x in (530, 556, 582):
        c.shape([(x, 84), (x + 12, 84), (x + 11, 160), (x + 1, 160)], "e9dfc4")
    return c.aged(191)


def edge(w, h):
    c = Canvas(w, h, "f0e8d2")
    x = 60
    for i, (word, colour) in enumerate((("TEA", "9c3a28"), ("SOUP", "2f5b52"), ("CHIPS", "9c3a28"),
                                        ("BUNS", "2f5b52"))):
        long = (170, 230, 270, 230)[i]
        c.text(word, x, 72, 56, 13.5, colour, fit=long, power=3.0)
        x += long + 34
        if i < 3:
            c.oval(x, 44, 8, 8, "d9a236")
        x += 34
    return c.aged(201, 0.2)


def slate(w, h):
    """What there is today, in chalk."""
    c = Canvas(w, h, "2c3330")
    smear = kit.clouds((h, w), 60, 211, 1.6, stretch=(1.0, 2.5))
    c.picture += (smear * 0.10)[..., None]
    c.text("TODAY", 44, 70, 40, 6.5, "f1efe6", fit=168)
    c.stroke([(40, 84), (128, 88), (216, 83)], 3.5, "e6c65a")
    for i, (word, price) in enumerate((("TEA", 1), ("SOUP", 2), ("CHIPS", 2), ("BUN", 1))):
        y = 134 + i * 48
        c.text(word, 32, y, 27, 4.6, "f1efe6", fit=(70, 88, 102, 70)[i])
        c.stroke([(142, y - 3), (182, y - 3)], 2.5, "8f9994")
        for k in range(price):
            c.oval(208 + k * 22 - 11 * (price - 1), y - 13, 8, 8, "e6c65a")
    c.text("GOALS ARE", 34, 330, 22, 3.8, "b8d3c4", fit=186)
    c.text("FREE", 82, 362, 22, 3.8, "b8d3c4", fit=92)
    grain = kit.clouds((h, w), 3, 212, 0.6)
    c.picture *= (0.80 + 0.35 * grain)[..., None]
    return c


# --- on the walls -------------------------------------------------------------------------

def lost(w, h):
    c = Canvas(w, h, "efe6cc")
    c.frame(6, 4, "a8392b")
    c.text("LOST", 20, 64, 42, 10, "a8392b", fit=136, power=3.0)
    x, y, r = 88, 118, 38
    c.oval(x, y, r + 3, r + 3, "2c2a28")
    c.oval(x, y, r, r, "f7f3e6")
    c.shape([(x + 14 * np.sin(a), y - 14 * np.cos(a)) for a in np.linspace(0, 2 * np.pi, 6)[:-1]], "2c2a28")
    for a in np.linspace(0, 2 * np.pi, 6)[:-1]:
        c.stroke([(x + 14 * np.sin(a), y - 14 * np.cos(a)), (x + 27 * np.sin(a), y - 27 * np.cos(a))], 3,
                 "2c2a28")
        c.oval(x + 35 * np.sin(a), y - 35 * np.cos(a), 6, 6, "2c2a28")
    c.text("ONE BALL", 26, 186, 20, 4.4, "2c2a28", fit=124)
    c.text("LAST SEEN", 34, 210, 13, 2.8, "4a4236", fit=108)
    c.text("OVER THE GARAGES", 20, 232, 13, 2.8, "4a4236", fit=136)
    return c.aged(221, 0.3, "cfc6ac")


def rain(w, h):
    c = Canvas(w, h, "2d5872")
    for i in range(26):
        x, y = (i * 47.3) % w, (i * 71.7) % h
        c.stroke([(x, y), (x - 4, y + 13)], 2.4, "6f9bb0", strength=0.8)
    c.text("RAIN SOON", 14, 46, 28, 6.6, "f1e7d0", fit=148)
    cx, cy = 88, 142
    c.shape(_circle(cx, cy, 68, 0, 180, 40, 0.95), "e8b23a")
    for k in range(5):
        c.oval(cx - 54.4 + 27.2 * k, cy + 2, 13.6, 10, "2d5872")
    c.stroke([(cx, cy - 72), (cx, cy + 40)] + [(cx + 10 - 10 * np.cos(a), cy + 40 + 11 * np.sin(a))
                                               for a in np.linspace(0, np.pi, 9)], 5, "f1e7d0")
    c.text("PUDDLE & SONS", 14, 224, 18, 4.0, "f1e7d0", fit=148)
    c.text("UMBRELLAS", 34, 244, 12, 2.8, "e8b23a", fit=108)
    return c.aged(231, 0.3, "cfc6ac")


def buns(w, h):
    c = Canvas(w, h, "d9812f")
    cx, cy = 88, 176
    for k in range(13):
        a, b = np.radians(180 * k / 13 + 3), np.radians(180 * (k + 0.55) / 13 + 3)
        c.shape([(cx, cy), (cx + 300 * np.cos(a), cy - 300 * np.sin(a)),
                 (cx + 300 * np.cos(b), cy - 300 * np.sin(b))], "e29a43")
    c.shape(_circle(cx, cy - 4, 62, 0, 180, 40, 0.86) + [(cx - 58, cy + 5), (cx + 58, cy + 5)], "7d4119")
    c.shape(_circle(cx, cy - 4, 56, 0, 180, 40, 0.84), "b66a2a")
    c.shape(_circle(cx - 6, cy - 18, 38, 8, 172, 30, 0.72), "cd8a43")
    c.text("HOT", 22, 66, 46, 11, "fbeed2", fit=132, power=3.2, shadow=("7d3d12", 3, 3))
    c.text("AT SIX", 44, 98, 21, 5, "5b3016", fit=88)
    c.box(0, 192, w, h, "5b3016")
    c.text("THE EARLY BUN", 14, 230, 20, 4.4, "fbeed2", fit=148)
    return c.aged(241, 0.3, "cfc6ac")


def studs(w, h):
    c = Canvas(w, h, "f0e8d2")
    c.frame(6, 5, "2c3330")
    c.text("WIPE YOUR STUDS", 34, 88, 50, 10.5, "2c3330", fit=464, power=3.0)
    return c.aged(251, 0.3, "8a8f8c")


ADVERTS = [umbrellas, wool, bakery, bicycles, plumbing, locksmith, removals, paints]


def main():
    sheet = np.zeros((H, W, 3))
    sheet[:] = kit.colour("8a7a60")

    def lay(canvas, x, y):
        sheet[y:y + canvas.h, x:x + canvas.w] = np.clip(canvas.picture, 0.02, 0.93)

    for i, paint in enumerate(ADVERTS):
        lay(paint(), i % 2 * AW, i // 2 * AH)
    for name, paint in (("tea", tea_card), ("snacks", snacks), ("edge", edge), ("slate", slate), ("lost", lost),
                        ("rain", rain), ("buns", buns), ("studs", studs)):
        x, y, w, h = PLACES[name]
        lay(paint(w, h), x, y)
    out = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else \
        os.path.join(ROOT, "godot", "art", "models", "stands", "signs.webp")
    kit.save(out, sheet, 88)


if __name__ == "__main__":
    main()
