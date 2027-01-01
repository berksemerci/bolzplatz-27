# SPDX-License-Identifier: GPL-2.0-or-later
"""The shops on the ground floor, each told by what is in its window and by a
sign with a picture, never by a word. Imported by flat_homes.py."""
import math

import numpy as np

import buildings as b

## Paints of shop fronts and of doors.
TONES = [((0.24, 0.38, 0.33), "own"), ((1, 1, 1), "accent"), ((0.5, 0.24, 0.2), "own"), ((0.26, 0.34, 0.45), "own"),
         ((0.86, 0.82, 0.72), "own"), ((0.6, 0.46, 0.33), "own"), ((0.74, 0.6, 0.34), "own")]
DOORS = [((1, 1, 1), "accent"), ((0.24, 0.37, 0.31), "own"), ((0.5, 0.23, 0.19), "own"), ((0.52, 0.38, 0.26), "own"),
         ((0.25, 0.33, 0.45), "own"), ((0.42, 0.44, 0.42), "own")]
WARM = (0.95, 0.9, 0.78)
## What a shop can sell.
KINDS = ("cup", "bread", "fruit", "bike", "scissors", "wash", "book", "dress", "tv", "flower", "pill", "shoe", "key")
AWNING = (0.93, 0.9, 0.83)
## Walls inside the shops.
INSIDE = [(0.96, 0.9, 0.76), (0.94, 0.92, 0.86), (0.9, 0.82, 0.68), (0.84, 0.9, 0.84)]


def _flat(kit, x0, y0, x1, y1, z):
    kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
            [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


def _bar(kit, x0, y0, z0, x1, y1, z1):
    kit.box((x0, y0, z0), (x1, y1, z1), 0.0, 1)


# --- pictures on signs ------------------------------------------------------------------------

def _round(kit, x, y, r, z, sides=14, inner=0.0):
    """A flat disc or ring that looks forward."""
    turns = [2 * math.pi * i / sides for i in range(sides)]
    if inner <= 0.0:
        p = [(x + math.cos(a) * r, y + math.sin(a) * r, z) for a in turns]
        kit.add(p, [list(range(sides))], [(q[0], q[1]) for q in p])
        return
    p = [(x + math.cos(a) * q, y + math.sin(a) * q, z) for q in (r, inner) for a in turns]
    faces = [[i, (i + 1) % sides, (i + 1) % sides + sides, i + sides] for i in range(sides)]
    kit.add(p, faces, [(p[i][0], p[i][1]) for f in faces for i in f])


def _shape(kit, points, z):
    """An outline, counter-clockwise, that looks forward."""
    kit.add([(x, y, z) for x, y in points], [list(range(len(points)))], points)


def _bone(kit, a, c, w, z):
    """A straight stroke of width `w`."""
    a, c = np.array(a, dtype=float), np.array(c, dtype=float)
    d = (c - a) / max(np.linalg.norm(c - a), 1e-6)
    n = np.array((-d[1], d[0])) * w / 2
    _shape(kit, [tuple(a - n), tuple(c - n), tuple(c + n), tuple(a + n)], z)


def picture(kit, what, size, z, paint, by="own"):
    """A picture about 2 * size high around the origin."""
    s = size
    kit.use("plain", paint, by)
    shape = lambda pts: _shape(kit, [(x * s, y * s) for x, y in pts], z)
    ring = lambda x, y, r, inner=0.0, n=14: _round(kit, x * s, y * s, r * s, z, n, inner * s)
    bone = lambda ax, ay, cx, cy, w: _bone(kit, (ax * s, ay * s), (cx * s, cy * s), w * s, z)
    if what == "cup":
        shape([(-0.62, 0.35), (-0.48, -0.45), (0.3, -0.45), (0.44, 0.35)])
        ring(0.56, 0.0, 0.28, 0.17, 12)
        bone(-0.8, -0.62, 0.7, -0.62, 0.13)
        for x in (-0.3, 0.1):
            bone(x, 0.5, x + 0.08, 0.85, 0.09)
    elif what == "bread":
        # A pretzel.
        for x in (-0.38, 0.38):
            ring(x, 0.2, 0.46, 0.27, 14)
        bone(-0.5, -0.1, 0.35, -0.62, 0.18)
        bone(0.5, -0.1, -0.35, -0.62, 0.18)
    elif what == "fruit":
        ring(-0.05, -0.15, 0.58, 0.0, 16)
        bone(0.0, 0.3, 0.1, 0.72, 0.1)
        shape([(0.1, 0.5), (0.42, 0.48), (0.66, 0.78), (0.3, 0.8)])
    elif what == "bike":
        for x in (-0.52, 0.52):
            ring(x, -0.25, 0.42, 0.33, 16)
        for stroke in ((-0.52, -0.25, -0.22, 0.28), (-0.22, 0.28, 0.34, 0.28), (0.52, -0.25, 0.28, 0.5),
                       (-0.05, -0.25, 0.34, 0.28), (-0.05, -0.25, -0.3, 0.45), (-0.52, -0.25, -0.05, -0.25),
                       (0.28, 0.5, 0.52, 0.55), (-0.45, 0.47, -0.15, 0.47)):
            bone(*stroke, 0.085)
    elif what == "scissors":
        for x in (-0.3, 0.3):
            ring(x, -0.55, 0.26, 0.14, 12)
        bone(-0.2, -0.36, 0.34, 0.85, 0.15)
        bone(0.2, -0.36, -0.34, 0.85, 0.15)
    elif what == "wash":
        shape([(-0.62, -0.75), (0.62, -0.75), (0.62, 0.75), (-0.62, 0.75)])
        kit.use("plain", (0.95, 0.93, 0.86))
        _round(kit, 0.0, -0.1 * s, 0.44 * s, z + 0.006, 16)
        kit.use("plain", (0.45, 0.66, 0.74))
        _shape(kit, [(x * s, y * s) for x, y in ((-0.38, -0.14), (-0.28, -0.36), (0.0, -0.5), (0.28, -0.36),
                                                 (0.38, -0.14), (0.15, -0.04), (-0.12, -0.2))], z + 0.012)
        kit.use("plain", (0.95, 0.93, 0.86))
        _shape(kit, [(x * s, y * s) for x, y in ((-0.48, 0.48), (0.1, 0.48), (0.1, 0.62), (-0.48, 0.62))], z + 0.006)
    elif what == "book":
        shape([(-0.8, -0.5), (-0.04, -0.66), (-0.04, 0.46), (-0.8, 0.6)])
        shape([(0.04, -0.66), (0.8, -0.5), (0.8, 0.6), (0.04, 0.46)])
    elif what == "dress":
        shape([(-0.62, -0.75), (0.62, -0.75), (0.2, 0.12), (-0.2, 0.12)])
        shape([(-0.2, 0.12), (0.2, 0.12), (0.34, 0.72), (0.14, 0.72), (0.0, 0.46), (-0.14, 0.72), (-0.34, 0.72)][:3]
              + [(0.0, 0.46), (-0.34, 0.72)])
    elif what == "tv":
        shape([(-0.8, -0.55), (0.8, -0.55), (0.8, 0.45), (-0.8, 0.45)])
        bone(0.0, 0.45, -0.34, 0.9, 0.07)
        bone(0.0, 0.45, 0.34, 0.9, 0.07)
        kit.use("plain", (0.95, 0.93, 0.86))
        _shape(kit, [(x * s, y * s) for x, y in ((-0.66, -0.4), (0.36, -0.4), (0.36, 0.3), (-0.66, 0.3))], z + 0.006)
    elif what == "flower":
        for i in range(6):
            a = i * math.pi / 3
            ring(math.cos(a) * 0.36, 0.24 + math.sin(a) * 0.36, 0.22, 0.0, 10)
        bone(0.0, -0.1, 0.0, -0.85, 0.1)
        shape([(0.0, -0.6), (0.4, -0.5), (0.5, -0.2), (0.12, -0.34)])
    elif what == "pill":
        shape([(-0.22, -0.7), (0.22, -0.7), (0.22, 0.7), (-0.22, 0.7)])
        shape([(-0.7, -0.22), (-0.22, -0.22), (-0.22, 0.22), (-0.7, 0.22)])
        shape([(0.22, -0.22), (0.7, -0.22), (0.7, 0.22), (0.22, 0.22)])
    elif what == "shoe":
        shape([(-0.75, -0.3), (0.8, -0.3), (0.76, 0.0), (0.2, 0.18), (-0.1, 0.56), (-0.7, 0.5)])
        bone(-0.75, -0.42, 0.8, -0.42, 0.12)
    elif what == "key":
        ring(-0.45, 0.0, 0.36, 0.2, 14)
        bone(-0.12, 0.0, 0.85, 0.0, 0.14)
        bone(0.55, 0.0, 0.55, -0.34, 0.13)
        bone(0.78, 0.0, 0.78, -0.3, 0.13)
    elif what == "ball":
        # A football: a pale disc with dark patches, one whole and five cut by its edge.
        ring(0.0, 0.0, 0.84, 0.0, 18)
        kit.use("plain", (0.95, 0.94, 0.9))
        _round(kit, 0.0, 0.0, 0.76 * s, z + 0.005, 18)
        kit.use("plain", paint, by)
        turns = [math.pi / 2 + i * 2 * math.pi / 5 for i in range(5)]
        on = lambda a, r: (math.cos(a) * r * s, math.sin(a) * r * s)
        _shape(kit, [on(a, 0.27) for a in turns], z + 0.01)
        for a in turns:
            _shape(kit, [on(a - 0.2, 0.55), on(a - 0.36, 0.76), on(a, 0.78), on(a + 0.36, 0.76), on(a + 0.2, 0.55)],
                   z + 0.01)
            _bone(kit, on(a, 0.26), on(a, 0.56), 0.05 * s, z + 0.01)


def hanging(kit, x, y, what, paint, by="own", out=0.95):
    """A sign on an arm, seen from along the street."""
    with kit.at(x, y, 0.0):
        kit.use("iron")
        kit.tube([(0, 0.5, 0.0), (0, 0.5, out)], 0.018, 4)
        kit.tube([(0, 0.16, 0.02), (0, 0.48, 0.42)], 0.01, 3)
        with kit.at(0.0, 0.03, out * 0.58, turn=90):
            with kit.at(tilt=90):
                kit.use("plain", paint, by)
                kit.turned([(0.0, -0.035), (0.37, -0.035), (0.37, 0.035), (0.0, 0.035)], 14)
            for s in (0, 180):
                with kit.at(turn=s):
                    picture(kit, what, 0.24, 0.042, WARM)


# --- awnings --------------------------------------------------------------------------------

def awning(kit, x0, x1, y, kind, paint, by, out=1.3, drop=0.62):
    """Canvas over a window: striped, in one tone, or round like a shell."""
    back = 0.06
    if kind == "round":
        count = 7
        for i in range(count):
            a, c = x0 + (x1 - x0) * i / count, x0 + (x1 - x0) * (i + 1) / count
            kit.use("canvas", paint, by).shade(0.03)
            arc = [(y - drop - 0.16, out * 0.8), (y - drop, out * 0.8), (y - drop * 0.52, out * 0.74),
                   (y - drop * 0.16, out * 0.45), (y, back)]
            kit.surface([[(a, h, z), (c, h, z)] for h, z in arc])
        for x, flip in ((x0, False), (x1, True)):
            ring = [(x, y - drop - 0.16, back), (x, y - drop - 0.16, out * 0.8), (x, y - drop, out * 0.8),
                    (x, y - drop * 0.52, out * 0.74), (x, y - drop * 0.16, out * 0.45), (x, y, back)]
            kit.add(ring if flip is False else ring[::-1], [list(range(6))], [(q[2], q[1]) for q in
                                                                             (ring if not flip else ring[::-1])])
        return
    count = (max(5, round((x1 - x0) / 0.36)) | 1) if kind == "stripe" else 1
    for i in range(count):
        a, c = x0 + (x1 - x0) * i / count, x0 + (x1 - x0) * (i + 1) / count
        pale = i % 2
        kit.use("canvas", AWNING if pale else paint, "own" if pale else by)
        rows = [[(a, y - drop - 0.22, out), (c, y - drop - 0.22, out)], [(a, y - drop, out), (c, y - drop, out)],
                [(a, y, back), (c, y, back)]]
        kit.surface(rows)
        kit.surface([[(q[0], q[1] - 0.012, q[2] - 0.012) for q in r] for r in rows], flip=True)
    kit.use("plain", (0.8, 0.79, 0.74))
    kit.box((x0, y - 0.03, 0.0), (x1, y + 0.1, 0.12), 0.0, 0)
    for x in (x0 + 0.04, x1 - 0.04):
        kit.tube([(x, y - drop - 0.02, out - 0.03), (x, y - drop * 1.3, 0.02)], 0.014, 4)


# --- what is in the window --------------------------------------------------------------------

def _shelves(kit, a, c, levels, z=-0.52, paint=(0.72, 0.58, 0.42)):
    for y in levels:
        kit.use("plain", paint)
        _bar(kit, a, y - 0.035, z, c, y, z + 0.3)


def goods(kit, a, c, low, what, rng):
    """What stands behind the glass of a shop, from x `a` to `c`, over `low`."""
    z = -0.42
    wide = c - a
    if what in ("bread", "pill", "shoe"):
        _shelves(kit, a, c, (low + 0.04, low + 0.56, low + 1.06))
        for y in (low + 0.04, low + 0.56, low + 1.06):
            x = a + 0.16
            while x < c - 0.14:
                if what == "bread":
                    long = float(rng.uniform(0.13, 0.22))
                    kit.use("plaster", (0.84, 0.57, 0.3)).shade(0.18)
                    with kit.at(x - long * 0.9, y + 0.07, z + 0.1, roll=-90):
                        kit.turned([(0.0, 0.0), (0.07, 0.05), (0.08, long), (0.07, 2 * long - 0.05), (0.0, 2 * long)],
                                   6)
                    x += 2 * long + 0.07
                elif what == "pill":
                    kit.use("plain", [(0.94, 0.92, 0.88), (0.45, 0.66, 0.56), (0.86, 0.6, 0.45)][int(rng.integers(3))])
                    w = float(rng.uniform(0.07, 0.14))
                    kit.box((x - w, y, z), (x + w, y + float(rng.uniform(0.16, 0.34)), z + 0.16), 0.0, 1)
                    x += 2 * w + 0.07
                else:
                    kit.use("plain", [(0.35, 0.24, 0.18), (0.6, 0.2, 0.2), (0.85, 0.8, 0.7), (0.2, 0.25, 0.34)][
                        int(rng.integers(4))])
                    kit.prism([(x - 0.12, y), (x + 0.15, y), (x + 0.14, y + 0.05), (x - 0.02, y + 0.09),
                               (x - 0.04, y + 0.15),
                               (x - 0.12, y + 0.14)], z, z + 0.1, 0.0)
                    x += 0.36
    elif what == "book":
        _shelves(kit, a, c, (low + 0.04, low + 0.48, low + 0.92, low + 1.36))
        for y in (low + 0.04, low + 0.48, low + 0.92, low + 1.36):
            x = a + 0.05
            while x < c - 0.1:
                thick = float(rng.uniform(0.04, 0.09))
                kit.use("plain", [(0.62, 0.26, 0.22), (0.25, 0.38, 0.5), (0.8, 0.66, 0.4), (0.32, 0.46, 0.36),
                                  (0.88, 0.84, 0.76), (0.45, 0.32, 0.44)][int(rng.integers(6))])
                _flat(kit, x, y, x + thick, y + float(rng.uniform(0.24, 0.36)), z + 0.12)
                x += thick + (0.005 if rng.random() < 0.88 else 0.22)
    elif what == "cup":
        # Cakes on a counter, lamps over the tables.
        kit.use("timber", (0.55, 0.4, 0.28))
        _bar(kit, a, low, -0.7, c, low + 0.32, -0.35)
        for i in range(max(2, round(wide / 0.45))):
            x = a + 0.25 + i * 0.45
            if x > c - 0.15:
                break
            kit.use("plain", [(0.96, 0.92, 0.86), (0.9, 0.6, 0.62), (0.5, 0.33, 0.24), (0.95, 0.84, 0.56)][i % 4])
            with kit.at(x, low + 0.34, -0.5):
                kit.turned([(0.05, 0.0), (0.05, 0.08), (0.16, 0.1), (0.16, 0.22), (0.0, 0.25)], 9)
    elif what == "fruit":
        _shelves(kit, a, c, (low + 0.78, low + 1.24), -0.84, (0.62, 0.48, 0.35))
        for y in (low + 0.78, low + 1.24):
            x = a + 0.14
            while x < c - 0.12:
                # Jars of pickles and jam.
                r = float(rng.uniform(0.055, 0.085))
                kit.use("plain", [(0.72, 0.32, 0.26), (0.9, 0.66, 0.3), (0.5, 0.62, 0.36), (0.55, 0.3, 0.42)][
                    int(rng.integers(4))])
                with kit.at(x, y, -0.68):
                    kit.turned([(r, 0.0), (r, 0.2), (0.0, 0.24)], 6)
                x += 2 * r + 0.05
        for i in range(max(2, round(wide / 0.6))):
            x0 = a + 0.06 + i * 0.6
            if x0 + 0.5 > c:
                break
            kit.use("timber", (0.75, 0.6, 0.42))
            _bar(kit, x0, low, -0.6, x0 + 0.54, low + 0.24, -0.2)
            tone = FRUIT[int(rng.integers(len(FRUIT)))]
            for k in range(8):
                kit.use("plain", tone).shade(0.1)
                with kit.at(x0 + 0.09 + (k % 4) * 0.12, low + 0.27 + (k // 4) * 0.03, -0.28 - (k // 4) * 0.13):
                    kit.turned([(0.0, -0.07), (0.07, 0.0), (0.0, 0.07)], 6)
    elif what == "bike":
        for i in range(2 if wide > 2.0 else 1):
            x = a + wide * ((i + 0.5) / (2 if wide > 2.0 else 1))
            for k, r in enumerate((0.34, 0.3)):
                kit.use("rubber")
                _round(kit, x + (k - 0.5) * 0.9, low + 0.42, r, z + 0.05 * k, 14, r - 0.05)
            kit.use("steel", (1, 1, 1), "accent")
            for p, q in (((-0.45, 0.42), (-0.12, 0.85)), ((-0.12, 0.85), (0.34, 0.85)), ((0.45, 0.42), (0.3, 1.05)),
                         ((0.0, 0.42), (0.34, 0.85)), ((0.0, 0.42), (-0.18, 0.98)), ((-0.45, 0.42), (0.0, 0.42))):
                _bone(kit, (x + p[0], low + p[1]), (x + q[0], low + q[1]), 0.035, z + 0.06)
        for i in range(4):
            # Tyres on hooks above.
            kit.use("rubber")
            _round(kit, a + wide * (i + 0.5) / 4, low + 1.55, 0.27, z - 0.05, 12, 0.21)
    elif what == "scissors":
        # Two mirrors with a lamp each, and the chairs before them.
        for i in range(max(1, round(wide / 1.1))):
            x = a + wide * (i + 0.5) / max(1, round(wide / 1.1))
            kit.use("plain", (0.9, 0.82, 0.62))
            _flat(kit, x - 0.33, low + 0.5, x + 0.33, low + 1.5, z)
            kit.use("plain", (0.75, 0.84, 0.86))
            _flat(kit, x - 0.28, low + 0.55, x + 0.28, low + 1.45, z + 0.01)
            kit.use("canvas", (0.56, 0.2, 0.18))
            _bar(kit, x - 0.24, low + 0.0, z + 0.06, x + 0.24, low + 0.34, z + 0.3)
            _bar(kit, x - 0.22, low + 0.34, z + 0.24, x + 0.22, low + 0.8, z + 0.31)
    elif what == "wash":
        count = max(2, round(wide / 0.78))
        for i in range(count):
            x = a + wide * (i + 0.5) / count
            for j in range(2):
                y = low - 0.02 + j * 0.9
                kit.use("plain", (0.93, 0.93, 0.9))
                _bar(kit, x - 0.35, y, -0.8, x + 0.35, y + 0.86, z)
                kit.use("steel", (0.55, 0.6, 0.62))
                _round(kit, x, y + 0.4, 0.25, z + 0.012, 14, 0.17)
                kit.use("plain", [(0.6, 0.76, 0.84), (0.85, 0.6, 0.55), (0.75, 0.78, 0.6)][int(rng.integers(3))])
                _round(kit, x, y + 0.4, 0.17, z + 0.01, 12)
                kit.use("plain", (1, 1, 1), "accent")
                _flat(kit, x - 0.28, y + 0.72, x + 0.05, y + 0.8, z + 0.012)
    elif what == "dress":
        for i in range(max(2, round(wide / 0.8))):
            x = a + wide * (i + 0.5) / max(2, round(wide / 0.8))
            by = ["first", "second", "third", "accent"][int(rng.integers(4))]
            kit.use("timber", (0.7, 0.55, 0.4))
            kit.tube([(x, low, z), (x, low + 0.6, z)], 0.02, 4)
            kit.use("canvas", (1, 1, 1), by, size=0.6)
            with kit.at(x, low + 0.45, z):
                kit.turned([(0.27, 0.0), (0.15, 0.5), (0.13, 0.62), (0.17, 0.86), (0.05, 0.98), (0.0, 1.0)], 8,
                           squash=(1.0, 0.7))
    elif what == "tv":
        _shelves(kit, a, c, (low + 0.04, low + 0.78))
        for y in (low + 0.04, low + 0.78):
            x = a + 0.08
            while x < c - 0.5:
                w = float(rng.uniform(0.42, 0.62))
                if x + w > c:
                    break
                kit.use("timber", (0.5, 0.35, 0.24))
                _bar(kit, x, y, -0.5, x + w, y + w * 0.8, z + 0.08)
                b.pane(kit, x + 0.05, y + 0.06, x + w * 0.74, y + w * 0.72, z + 0.09)
                x += w + 0.1
    else:
        # Buckets of flowers on steps.
        for i in range(max(3, round(wide / 0.4))):
            x = a + wide * (i + 0.5) / max(3, round(wide / 0.4))
            bucket(kit, x, low + (i % 2) * 0.25, z + 0.05 - (i % 2) * 0.16, rng)


FRUIT = [(0.82, 0.26, 0.2), (0.93, 0.6, 0.22), (0.62, 0.74, 0.34), (0.94, 0.8, 0.34), (0.48, 0.28, 0.42),
         (0.42, 0.6, 0.32), (0.9, 0.45, 0.28)]
FLOWERS = [(0.9, 0.56, 0.66), (0.96, 0.94, 0.9), (0.94, 0.76, 0.34), (0.8, 0.3, 0.32), (0.66, 0.54, 0.82)]


def bucket(kit, x, y, z, rng, size=1.0):
    """A zinc bucket full of cut flowers."""
    with kit.at(x, y, z, scale=size):
        kit.use("steel", (0.7, 0.73, 0.73))
        kit.turned([(0.0, 0.0), (0.1, 0.0), (0.14, 0.3)], 7)
        tone = FLOWERS[int(rng.integers(len(FLOWERS)))]
        for i in range(8):
            a = i * 2.4
            r = 0.045 * math.sqrt(i) * 1.1
            kit.use("plain" if i % 4 else "moss", tone if i % 4 else (0.8, 1.0, 0.7)).shade(0.1)
            with kit.at(math.sin(a) * r, 0.44 + float(rng.uniform(-0.05, 0.08)), math.cos(a) * r, turn=i * 20):
                kit.turned([(0.0, -0.06), (0.065, 0.0), (0.0, 0.05)], 4)


def fruit_crate(kit, rng, tone=None, tilt=18):
    """A flat crate of fruit, tilted towards whoever looks."""
    tone = tone or FRUIT[int(rng.integers(len(FRUIT)))]
    with kit.at(tilt=tilt):
        kit.use("timber", (0.78, 0.62, 0.43)).shade(0.1)
        kit.box((-0.29, 0.0, -0.2), (0.29, 0.03, 0.2), 0.0, 0)
        for z in (-0.2, 0.19):
            kit.box((-0.29, 0.03, z), (0.29, 0.17, z + 0.015), 0.0, 0)
        for x in (-0.29, 0.275):
            kit.box((x, 0.03, -0.2), (x + 0.015, 0.17, 0.2), 0.0, 2)
        for i in range(15):
            kit.use("plain", tone).shade(0.12)
            with kit.at(-0.22 + (i % 5) * 0.11 + kit.between(-0.01, 0.01), 0.16 + kit.between(0.0, 0.03),
                        -0.13 + (i // 5) * 0.13, turn=i * 31):
                kit.turned([(0.0, -0.062), (0.062, 0.0), (0.0, 0.062)], 6)


# --- a shop front -------------------------------------------------------------------------------

def shop(kit, a, c, what, rng, level=2, tone=((0.24, 0.38, 0.33), "own"), side=1, cloth="stripe"):
    """A shop front from x `a` to `c` in the ground floor: a frame of wood, a
    large window on a low wall, a door at one `side`, a board with a picture
    above and a sign that hangs out."""
    paint, by = tone
    dull = tuple(p * 0.8 for p in paint)
    top, sill, head = 3.08, 0.52, 2.5
    door = 1.02
    # A room behind, so that the glass has something behind it at night.
    d0, d1 = (c - door - 0.1, c - 0.1) if side > 0 else (a + 0.1, a + door + 0.1)
    w0, w1 = (a + 0.12, d0 - 0.1) if side > 0 else (d1 + 0.1, c - 0.12)
    kit.use("plain", paint, by)
    for x0, y0, x1, y1, z in ((a, 0.0, a + 0.12, top, 0.05), (c - 0.12, 0.0, c, top, 0.05),
                              (a + 0.12, head + 0.02, c - 0.12, top, 0.02)):
        _slab(kit, x0, y0, -0.3, x1, y1, z)
    m = d0 - 0.1 if side > 0 else d1
    _slab(kit, m, 0.0, -0.3, m + 0.1, head + 0.02, 0.0)
    _slab(kit, w0, 0.0, -0.3, w1, sill, -0.02)
    kit.use("plain", dull, by)
    _slab(kit, w0, sill, -0.3, w1, sill + 0.07, 0.06)
    if level > 1:
        count = max(2, round((w1 - w0) / 0.7))
        for i in range(count):
            x0 = w0 + (w1 - w0) * i / count
            x1 = w0 + (w1 - w0) * (i + 1) / count
            _slab(kit, x0 + 0.07, 0.12, -0.02, x1 - 0.07, sill - 0.09, 0.0)
    # The glass: what is for sale lies before a back wall that shines at night.
    low = sill + 0.07
    if level > 1:
        kit.use("plain", tuple(p * 0.55 + 0.3 for p in (0.8, 0.72, 0.6)))
        _slab(kit, w0, low - 0.02, -0.85, w1, low, -0.05)
        for x0, x1 in ((w0 - 0.02, w0), (w1, w1 + 0.02)):
            kit.use("plain", (0.6, 0.52, 0.42))
            kit.box((x0, low, -0.86), (x1, head, -0.06), 0.0, 1)
        kit.use("plain", INSIDE[int(rng.integers(len(INSIDE)))])
        _flat(kit, w0, low, w1, head + 0.02, -0.86)
        goods(kit, w0 + 0.05, w1 - 0.05, low, what, rng)
        for i in range(2):
            with kit.at(w0 + (w1 - w0) * (0.28 + 0.44 * i), 2.18, -0.5):
                kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
                kit.turned([(0.0, -0.06), (0.06, -0.01), (0.045, 0.06)], 6)
    else:
        b.pane(kit, w0, low, w1, head + 0.02, -0.24)
    kit.use("plain", paint, by)
    _slab(kit, w0, head - 0.34, -0.1, w1, head - 0.28, -0.03)
    for i in range(1, max(1, round((w1 - w0) / 1.3))):
        x = w0 + (w1 - w0) * i / max(1, round((w1 - w0) / 1.3))
        _slab(kit, x - 0.03, low, -0.1, x + 0.03, head + 0.02, -0.03)
    # The door.
    b.pane(kit, d0, 0.1, d1, head + 0.02, -0.26)
    for x0, y0, x1, y1 in ((d0, 0.1, d0 + 0.12, 2.16), (d1 - 0.12, 0.1, d1, 2.16), (d0 + 0.12, 0.1, d1 - 0.12, 0.62),
                           (d0 + 0.12, 2.04, d1 - 0.12, 2.16), (d0, 2.16, d1, 2.24)):
        _slab(kit, x0, y0, -0.25, x1, y1, -0.18) if y0 < 2.1 else _slab(kit, x0, y0, -0.25, x1, y1, -0.1)
    # Curtain and card of the door.
    kit.use("canvas", WARM, size=0.5)
    _flat(kit, d0 + 0.12, 1.66, d1 - 0.12, 2.04, -0.25)
    kit.use("plain", paint, by)
    _slab(kit, d0 + 0.12, 1.02, -0.25, d1 - 0.12, 1.1, -0.19)
    if level > 1:
        kit.use("plain", (0.95, 0.93, 0.88))
        with kit.at((d0 + d1) / 2, 1.4, -0.24, roll=4):
            _flat(kit, -0.13, -0.09, 0.13, 0.09, 0.0)
    kit.use("plain", (0.86, 0.72, 0.4))
    hold = d0 + 0.05 if side > 0 else d1 - 0.09
    _slab(kit, hold, 0.95, -0.18, hold + 0.035, 1.3, -0.12)
    kit.use("concrete", b.STONE)
    kit.box((d0 - 0.06, 0.0, -0.28), (d1 + 0.06, 0.1, 0.22), 0.0, 0)
    # The board over it, its picture in the middle and lines beside it.
    m = (a + c) / 2
    if level > 0:
        with kit.at(m, (head + top) / 2 + 0.02, 0.0):
            picture(kit, what, 0.22, 0.028, WARM)
        kit.use("plain", WARM)
        for s in (-1, 1):
            x0, x1 = sorted((m + s * 0.42, m + s * ((c - a) / 2 - 0.3)))
            _flat(kit, x0, (head + top) / 2 + 0.0, x1, (head + top) / 2 + 0.045, 0.026)
    if cloth != "none":
        awning(kit, a + 0.02, c - 0.02, 3.34 if cloth != "round" else 3.4, cloth, paint if by != "own" else dull, by,
               out=1.25 if level > 1 else 1.1)
    if level > 1:
        hanging(kit, (a if side > 0 else c), 3.02, what, paint, by)
    if what == "scissors" and level > 0:
        # The pole of a barber, which turns in every town of the world.
        x = (a if side < 0 else c) + 0.14 * side
        with kit.at(x, 1.35, 0.2):
            kit.use("steel", (0.8, 0.8, 0.78))
            kit.turned([(0.0, -0.08), (0.1, -0.05), (0.1, 0.0)], 9)
            for i in range(5):
                kit.use("plain", [(0.94, 0.93, 0.9), (0.78, 0.24, 0.22), (0.94, 0.93, 0.9), (0.24, 0.4, 0.62),
                                  (0.94, 0.93, 0.9)][i])
                kit.surface([[(math.sin(t + y * 4.5) * 0.085, y, math.cos(t + y * 4.5) * 0.085)
                              for t in (i * 2 * math.pi / 5, (i + 1) * 2 * math.pi / 5)]
                              for y in np.linspace(0.0, 0.7, 7)])
            kit.use("steel", (0.8, 0.8, 0.78))
            kit.turned([(0.1, 0.7), (0.1, 0.75), (0.0, 0.84)], 9)


def _slab(kit, x0, y0, z0, x1, y1, z1):
    """A block out of a wall without its back."""
    p = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1),
         (x0, y1, z1)]
    faces = [[4, 5, 6, 7], [7, 6, 2, 3], [0, 1, 5, 4], [0, 4, 7, 3], [5, 1, 2, 6]]
    uv = []
    for k, f in enumerate(faces):
        for i in f:
            x, y, z = p[i]
            uv.append((x, y) if k == 0 else ((x, z) if k < 3 else (z, y)))
    kit.add(p, faces, uv)
