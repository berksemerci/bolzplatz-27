# SPDX-License-Identifier: GPL-2.0-or-later
"""Where there is tea: a trestle table under a parasol, a hut of boards, and a
proper kiosk. The middle of the room each may take up is over the origin; who
buys something stands at -y.
"""

import numpy as np

import plan
import signs
from kit import (ACCENT, BARE, BOARD, CLOTH, CONCRETE, LAMP, PLASTIC, RUST, SHEET, STEEL, TIMBER,
                 WHITE, ZINC, Shape)
from planks import crate, stone

CREAM = (0.90, 0.86, 0.76)
CUP = (0.93, 0.92, 0.88)


def urn(s, x, y, z, size=1.0):
    k = size
    s.use(ZINC)
    s.lathe([(0.13 * k, 0.0), (0.13 * k, 0.03 * k), (0.15 * k, 0.05 * k), (0.15 * k, 0.40 * k),
             (0.155 * k, 0.41 * k), (0.12 * k, 0.45 * k), (0.02 * k, 0.48 * k), (0.02 * k, 0.51 * k),
             (0.0, 0.52 * k)], 14, (x, y, z))
    s.tube([(x, y - 0.14 * k, z + 0.09 * k), (x, y - 0.21 * k, z + 0.09 * k),
            (x, y - 0.215 * k, z + 0.06 * k)], 0.012 * k, 6, True)
    s.use(STEEL, (0.13, 0.12, 0.12))
    s.box((x - 0.012, y - 0.2 * k, z + 0.1 * k), (x + 0.012, y - 0.17 * k, z + 0.145 * k), 0.003)
    for side in (-1, 1):
        s.tube([(x + side * 0.15 * k, y, z + 0.28 * k), (x + side * 0.185 * k, y, z + 0.29 * k),
                (x + side * 0.185 * k, y, z + 0.34 * k), (x + side * 0.15 * k, y, z + 0.35 * k)],
               0.008 * k, 5)


def cups(s, x, y, z, count):
    """A stack of cups on its head, and one the right way up beside it."""
    s.use(PLASTIC, CUP)
    s.lathe([(0.037, 0.0), (0.030, 0.09 + 0.014 * count), (0.0, 0.092 + 0.014 * count)], 8, (x, y, z))
    s.lathe([(0.026, 0.0), (0.037, 0.09), (0.032, 0.088), (0.03, 0.07), (0.0, 0.07)], 8,
            (x + 0.09, y - 0.03, z))


def buns(s, x, y, z, across=4, deep=2):
    s.use(ZINC)
    s.box((x - 0.05 * across - 0.02, y - 0.055 * deep - 0.01, z),
          (x + 0.05 * across + 0.02, y + 0.055 * deep + 0.01, z + 0.015), 0.004)
    for i in range(across):
        for j in range(deep):
            s.use(PLASTIC, (0.74, 0.47, 0.2) if (i + j) % 3 else (0.80, 0.56, 0.28))
            s.lathe([(0.044, 0.0), (0.047, 0.018), (0.035, 0.042), (0.0, 0.052)], 7,
                    (x + (i - (across - 1) / 2) * 0.1, y + (j - (deep - 1) / 2) * 0.11, z + 0.015))


def bottles(s, x, y, z, count, step=0.085):
    paints = [(0.55, 0.23, 0.12), (0.26, 0.42, 0.22), (0.80, 0.66, 0.28), (0.60, 0.18, 0.2)]
    for i in range(count):
        s.use(PLASTIC, paints[s.rng.integers(4)])
        s.lathe([(0.03, 0.0), (0.03, 0.14), (0.012, 0.19), (0.012, 0.24), (0.0, 0.24)], 6,
                (x + i * step, y, z))


def lantern(s, x, y, z):
    s.use(STEEL, (0.62, 0.17, 0.13))
    s.lathe([(0.065, 0.0), (0.065, 0.035), (0.03, 0.05), (0.03, 0.065)], 10, (x, y, z))
    s.lathe([(0.045, 0.17), (0.05, 0.18), (0.03, 0.215), (0.0, 0.22)], 10, (x, y, z))
    s.use(LAMP, WHITE)
    s.lathe([(0.03, 0.065), (0.045, 0.1), (0.045, 0.14), (0.035, 0.17)], 10, (x, y, z))
    s.use(ZINC)
    for side in (-1, 1):
        s.tube([(x + side * 0.05, y, z + 0.04), (x + side * 0.062, y, z + 0.11),
                (x + side * 0.045, y, z + 0.18)], 0.004, 4)


def canopy(s, x, y, top, radius, rise, valance=0.13, parts=8):
    """A parasol in two paints."""
    rib = [(0.0, top), (radius * 0.55, top - rise * 0.42), (radius, top - rise)]
    for k in range(parts):
        a0, a1 = 2 * np.pi * k / parts, 2 * np.pi * (k + 1) / parts
        s.use(CLOTH, ACCENT if k % 2 else CREAM)
        for (r0, z0), (r1, z1) in zip(rib[:-1], rib[1:]):
            rows = [[(x + r * np.cos(a), y + r * np.sin(a), z) for a in (a0, a1)]
                    for r, z in ((r1, z1), (r0, z0))]
            # A little hollow between the ribs.
            s.grid(rows, both=True, age=[[0.0, 0.0], [0.0, 0.0]])
        edge = []
        for t in np.linspace(0, 1, 5):
            a = a0 + (a1 - a0) * t
            chord = np.cos(np.pi / parts) / np.cos((t - 0.5) * 2 * np.pi / parts)
            drop = valance * (0.62 + 0.38 * np.sin(np.pi * t))
            edge.append((x + radius * chord * np.cos(a), y + radius * chord * np.sin(a), drop))
        z = top - rise
        s.grid([[(p, q, z - d) for p, q, d in edge], [(p, q, z) for p, q, _ in edge]], both=True,
               age=[[0.22] * 5, [0.0] * 5])


def first():
    """A table with an urn on it."""
    s = Shape(81)
    top = 0.76
    # The trestles and the table: a door that has found new work.
    for x in (-0.75, 0.75):
        s.use(TIMBER, BARE, 0.0, 0.3)
        s.box((x - 0.03, -0.62, top - 0.11), (x + 0.03, 0.02, top - 0.04), 0.004, grain=1)
        for y in (-0.3 - 0.26, -0.3 + 0.26):
            for d in (-1, 1):
                s.beam((x + d * 0.2, y, 0.0), (x, y, top - 0.08), 0.055, 0.03, (0, 1, 0), 0.004)
        s.beam((x - 0.13, -0.3, 0.24), (x + 0.13, -0.3, 0.24), 0.05, 0.02, (0, 1, 0), 0.003)
    s.use(TIMBER, (0.40, 0.55, 0.55), 0.7, 0.3)
    s.box((-1.05, -0.66, top - 0.04), (1.05, 0.06, top), 0.006, 3)
    # A cloth over it, longer in front.
    us = np.linspace(-1, 1, 15)
    fold = 0.018 * np.sin(us * 21.0) + 0.012 * np.sin(us * 9.0 + 1.0)
    s.use(CLOTH, ACCENT)
    x, z = us * 0.92, np.full(15, top + 0.004)
    s.grid([np.stack([x, np.full(15, -0.675) - 0.03 - fold, top - 0.36 + 0.02 * np.sin(us * 7)], -1),
            np.stack([x, np.full(15, -0.67) - fold * 0.4, top - 0.12 + 0 * us], -1),
            np.stack([x, np.full(15, -0.668), z], -1), np.stack([x, np.full(15, 0.0), z], -1)],
           both=True, age=[[0.06] * 15, [0.02] * 15, [0.0] * 15, [0.0] * 15])
    s.use(CLOTH, CREAM)
    s.box((-0.92, -0.45, top + 0.004), (0.92, -0.25, top + 0.007), 0.001, back=False)
    urn(s, 0.55, -0.27, top + 0.006, 1.0)
    cups(s, 0.22, -0.45, top + 0.006, 7)
    cups(s, 0.30, -0.24, top + 0.006, 11)
    buns(s, -0.35, -0.36, top + 0.006, 5, 2)
    lantern(s, -0.80, -0.2, top + 0.006)
    s.use(PLASTIC, (0.86, 0.78, 0.55))
    s.lathe([(0.055, 0.0), (0.06, 0.1), (0.055, 0.13), (0.0, 0.13)], 10, (0.02, -0.18, top + 0.006))
    # A card with the word that matters.
    s.use(TIMBER, WHITE, 1.0, 0.3)
    s.sign((-0.42, -0.735, 0.30), (0.84, 0, 0), (0, 0.02, 0.36), signs.BOXES["tea"], 1)
    # The parasol and its foot.
    s.use(CONCRETE)
    s.lathe([(0.24, 0.0), (0.24, 0.07), (0.05, 0.1), (0.05, 0.3), (0.03, 0.3)], 12, (0.05, 0.42, 0.0))
    s.use(TIMBER, BARE, 0.0, 0.2)
    s.tube([(0.05, 0.42, 0.2), (0.05, 0.42, 2.52)], 0.023, 7)
    canopy(s, 0.05, 0.42, 2.52, 1.35, 0.42)
    s.use(TIMBER, BARE, 0.0, 0.2)
    s.lathe([(0.03, 2.50), (0.035, 2.54), (0.0, 2.59)], 7, (0.05, 0.42, 0))
    # Behind it: a stool, a cool box, crates.
    s.use(TIMBER, BARE, 0.0, 0.35)
    s.box((-0.55, 0.42, 0.44), (-0.23, 0.74, 0.475), 0.008)
    for dx in (-0.13, 0.13):
        for dy in (-0.13, 0.13):
            s.beam((-0.39 + dx * 1.25, 0.58 + dy * 1.25, 0.0), (-0.39 + dx, 0.58 + dy, 0.45), 0.035, 0.035,
                   (0, -1, 0), 0.003, ends=False)
    s.use(PLASTIC, (0.24, 0.42, 0.62))
    s.box((0.75, 0.45, 0.0), (1.25, 0.80, 0.30), 0.02)
    s.use(PLASTIC, (0.90, 0.90, 0.88))
    s.box((0.735, 0.435, 0.30), (1.265, 0.815, 0.36), 0.02)
    crate(s.put(-1.35, 0.35, 0.0, 8), 0, 0)
    crate(s.put(-1.33, 0.37, 0.26, -5), 0, 0, (0.75, 0.6, 0.2))
    s.put()
    return s


def _cladding(s, x0, x1, y, z0, z1, out, paint, wide=0.135, left=(0.5, 0.8), skip=None):
    """Upright boards on a wall at y; it looks to -y or, with `out` = 1, to +y.
    `skip` = (x0, x1, z0, z1) is a hole in it."""
    count = max(1, round((x1 - x0) / wide))
    step = (x1 - x0) / count
    for i in range(count):
        a, b = x0 + step * i + 0.003, x0 + step * (i + 1) - 0.003
        spans = [(z0, z1)]
        if skip and a < skip[1] and b > skip[0]:
            spans = [(z0, skip[2]), (skip[3], z1)]
        for p, q in spans:
            if q - p < 0.03:
                continue
            share = s.rng.uniform(*left)
            s.use(TIMBER, paint, share, s.rng.uniform(0.2, 0.6))
            deep = s.rng.uniform(0.0, 0.004)
            s.beam(((a + b) / 2, y + out * deep, p), ((a + b) / 2, y + out * deep, q), b - a, 0.02,
                   (0, out, 0), 0.004, back=False, ends=True)


def second():
    """A hut of boards that somebody has painted, with a flap in front."""
    s = Shape(82)
    x0, x1, y0, y1 = -1.35, 1.35, -0.55, 1.35
    low, front_top, back_top = 0.14, 2.42, 2.12
    s.use(CONCRETE)
    for x in (x0 + 0.12, 0.0, x1 - 0.12):
        for y in (y0 + 0.12, y1 - 0.12):
            s.box((x - 0.1, y - 0.1, -0.02), (x + 0.1, y + 0.1, 0.10), 0.01, back=False)
    s.use(TIMBER, BARE, 0.0, 0.5)
    s.box((x0 + 0.02, y0 + 0.02, 0.08), (x1 - 0.02, y1 - 0.02, low), 0.004)
    hatch = (-0.95, 0.65, 1.0, 1.95)
    _cladding(s, x0, x1, y0, low - 0.04, front_top, -1, ACCENT, skip=hatch)
    _cladding(s, x0, x1, y1, low - 0.04, back_top, 1, ACCENT, left=(0.35, 0.65))
    # The sides follow the roof.
    for side, x in ((-1, x0), (1, x1)):
        count = 14
        for i in range(count):
            a = y0 + (y1 - y0) * i / count + 0.003
            b = y0 + (y1 - y0) * (i + 1) / count - 0.003
            m = (a + b) / 2
            top = front_top + (back_top - front_top) * (m - y0) / (y1 - y0)
            s.use(TIMBER, ACCENT, s.rng.uniform(0.4, 0.8), s.rng.uniform(0.2, 0.6))
            s.beam((x, m, low - 0.04), (x, m, top), b - a, 0.02, (side, 0, 0), 0.004, back=False)
    # Corner boards and the frame of the hatch.
    s.use(TIMBER, WHITE, 0.85, 0.3)
    for x in (x0, x1):
        for y, z in ((y0, front_top), (y1, back_top)):
            s.box((x - 0.05, y - 0.018 if y < 0 else y - 0.05, low - 0.05),
                  (x + 0.05, y + 0.05 if y < 0 else y + 0.018, z), 0.005, grain=2)
    hx0, hx1, hz0, hz1 = hatch
    for a, b in ((hx0 - 0.05, hx0 + 0.02), (hx1 - 0.02, hx1 + 0.05)):
        s.box((a, y0 - 0.03, hz0), (b, y0 + 0.05, hz1), 0.005, grain=2)
    s.box((hx0 - 0.05, y0 - 0.03, hz1 - 0.02), (hx1 + 0.05, y0 + 0.05, hz1 + 0.06), 0.005)
    # Inside: walls in cream, a shelf with bottles, the urn.
    s.use(TIMBER, CREAM, 0.95, 0.2)
    s.panel((x0 + 0.05, y1 - 0.06, low), (x1 - x0 - 0.1, 0, 0), (0, 0, 2.0), 1, (2, 2))
    s.panel((x0 + 0.04, y0 + 0.03, low), (0, y1 - y0 - 0.06, 0), (0, 0, 2.1), 1)
    s.panel((x1 - 0.04, y1 - 0.03, low), (0, y0 - y1 + 0.06, 0), (0, 0, 2.1), 1)
    s.use(TIMBER, BARE, 0.0, 0.2)
    for z in (1.32, 1.68):
        s.box((x0 + 0.08, y1 - 0.28, z), (x1 - 0.08, y1 - 0.06, z + 0.025), 0.003)
    bottles(s, -0.95, y1 - 0.18, 1.345, 9)
    bottles(s, 0.0, y1 - 0.18, 1.705, 7)
    s.use(PLASTIC, (0.75, 0.6, 0.3))
    for i in range(4):
        s.lathe([(0.05, 0.0), (0.055, 0.12), (0.045, 0.15), (0.0, 0.15)], 8,
                (-0.85 + 0.15 * i, y1 - 0.18, 1.705))
    # The counter, half inside and half outside.
    s.use(TIMBER, BARE, 0.0, 0.15)
    s.box((hx0 - 0.08, y0 - 0.27, hz0 - 0.045), (hx1 + 0.08, y0 + 0.35, hz0), 0.006, 2)
    for x in (hx0 + 0.15, hx1 - 0.15):
        s.beam((x, y0 - 0.02, hz0 - 0.32), (x, y0 - 0.22, hz0 - 0.06), 0.05, 0.03, (0, -1, 1), 0.004)
    urn(s, 0.40, y0 + 0.14, hz0, 0.9)
    cups(s, 0.12, y0 - 0.10, hz0, 9)
    buns(s, -0.55, y0 - 0.06, hz0, 4, 2)
    # The flap, held up by two sticks.
    s.use(TIMBER, ACCENT, 0.7, 0.4)
    reach, rise = 0.80, 0.24
    for i in range(6):
        a = hx0 + (hx1 - hx0) * i / 6 + 0.003
        b = hx0 + (hx1 - hx0) * (i + 1) / 6 - 0.003
        s.use(TIMBER, ACCENT, s.rng.uniform(0.55, 0.85), 0.4)
        s.beam(((a + b) / 2, y0 - 0.03, hz1 + 0.05), ((a + b) / 2, y0 - reach, hz1 + rise), b - a, 0.02,
               (0, 0, 1), 0.003)
    s.use(TIMBER, WHITE, 0.85, 0.3)
    s.beam((hx0, y0 - reach + 0.05, hz1 + rise - 0.03), (hx1, y0 - reach + 0.05, hz1 + rise - 0.03), 0.06,
           0.022, (0, 0, 1), 0.003)
    s.use(TIMBER, BARE, 0.0, 0.3)
    for x in (hx0 + 0.03, hx1 - 0.03):
        s.beam((x, y0 - 0.03, hz0 + 0.45), (x, y0 - reach + 0.08, hz1 + rise - 0.03), 0.03, 0.025,
               (0, -1, 0), 0.003)
    # The roof: sheets on rafters, with two stones on them.
    s.use(TIMBER, BARE, 0.0, 0.5)
    slope = (back_top - front_top) / (y1 - y0)
    for x in (x0 + 0.1, -0.45, 0.45, x1 - 0.1):
        s.beam((x, y0 - 0.2, front_top + 0.03 - 0.2 * slope), (x, y1 + 0.12, back_top + 0.03 + 0.12 * slope),
               0.05, 0.07, chamfer=0.004)
    s.use(SHEET, (0.62, 0.63, 0.62))
    ys = (y0 - 0.26, y1 + 0.18)
    rows = [[(x, y, front_top + 0.08 + slope * (y - y0)) for x in (x0 - 0.14, 0, x1 + 0.14)] for y in ys]
    uv = [[(v, x) for x in (0.0, 1.5, 3.0)] for v in (0.0, 2.3)]
    s.grid(rows, uv, both=True)
    for x, y in ((-0.8, 0.9), (0.9, 0.5)):
        s.put(x, y, front_top + 0.085 + slope * (y - y0), 25 * x)
        stone(s, 0, 0, (0.3, 0.16, 0.13))
    s.put()
    # The name of the house over the hatch, and what there is beside it.
    s.use(TIMBER, WHITE, 1.0, 0.3)
    s.sign((0.74, y0 - 0.045, 0.98), (0.52, 0, 0), (0, 0, 0.78), signs.BOXES["slate"])
    s.use(TIMBER, BARE, 0.0, 0.2)
    s.box((0.715, y0 - 0.042, 0.955), (1.285, y0 - 0.015, 1.785), 0.004, grain=2)
    s.sign((-0.95, y0 - 0.034, 0.36), (1.6, 0, 0), (0, 0, 0.46), signs.BOXES["snacks"], 1)
    # A bulb under the flap, a gas bottle, crates, a bin.
    s.use(STEEL, (0.15, 0.16, 0.17))
    s.lathe([(0.09, 0.0), (0.03, 0.06), (0.02, 0.09)], 8, (-0.15, y0 - 0.45, hz1 + 0.04))
    s.use(LAMP, WHITE)
    s.lathe([(0.0, -0.05), (0.035, -0.03), (0.035, 0.0), (0.02, 0.03)], 8, (-0.15, y0 - 0.45, hz1 + 0.04))
    s.use(STEEL, (0.70, 0.30, 0.16))
    s.lathe([(0.15, 0.0), (0.155, 0.04), (0.155, 0.45), (0.10, 0.56), (0.04, 0.58), (0.04, 0.63),
             (0.0, 0.63)], 12, (1.62, 0.95, 0.0))
    crate(s.put(1.66, 0.35, 0.0, 6), 0, 0)
    crate(s.put(1.64, 0.36, 0.26, -4), 0, 0, (0.75, 0.6, 0.2))
    crate(s.put(1.68, 0.34, 0.52, 9), 0, 0, (0.25, 0.42, 0.3))
    s.put()
    bin_(s, -1.75, -0.35)
    return s


def bin_(s, x, y):
    s.use(RUST, ACCENT)
    s.lathe([(0.21, 0.0), (0.215, 0.02), (0.215, 0.72), (0.235, 0.74), (0.21, 0.74), (0.19, 0.5),
             (0.0, 0.5)], 12, (x, y, 0.0))


def new_bin(s, x, y):
    """One that was bought: painted, with a lid that has a hole."""
    s.use(STEEL, BOARD)
    s.lathe([(0.16, 0.03), (0.185, 0.05), (0.2, 0.70), (0.215, 0.71), (0.215, 0.74), (0.12, 0.80),
             (0.12, 0.72), (0.0, 0.72)], 16, (x, y, 0.0))
    s.use(ZINC)
    s.lathe([(0.17, 0.0), (0.17, 0.035)], 16, (x, y, 0.0))


def table(s, x, y):
    """A table to stand at, with what somebody has left on it."""
    s.use(STEEL, WHITE)
    s.lathe([(0.23, 0.0), (0.23, 0.02), (0.03, 0.05), (0.028, 1.03), (0.12, 1.06)], 18, (x, y, 0.0))
    s.use(TIMBER, BARE, 0.0, 0.08)
    s.lathe([(0.0, 1.06), (0.33, 1.06), (0.34, 1.075), (0.33, 1.09), (0.0, 1.09)], 22, (x, y, 0.0))
    s.use(PLASTIC, CUP)
    s.lathe([(0.026, 0.0), (0.037, 0.09), (0.032, 0.088), (0.03, 0.07), (0.0, 0.07)], 8,
            (x + 0.12, y - 0.08, 1.09))
    s.lathe([(0.026, 0.0), (0.037, 0.09), (0.032, 0.088), (0.03, 0.07), (0.0, 0.07)], 8,
            (x - 0.14, y + 0.06, 1.09))


def third():
    """A proper kiosk: panels in both paints, a wide window, an awning, lamps."""
    s = Shape(83)
    x0, x1, y0, y1 = -1.95, 1.15, -0.30, 1.40
    base, top = 0.10, 2.46
    s.use(CONCRETE)
    s.box((x0 - 0.12, y0 - 0.55, -0.04), (x1 + 0.12, y1 + 0.05, base - 0.03), 0.015, 3, back=False)
    hatch = (x0 + 0.28, x1 - 0.92, 1.02, 2.05)
    hx0, hx1, hz0, hz1 = hatch
    # Walls: panels below, light ones above.
    s.use(STEEL, ACCENT)
    s.panel((x0, y0, base), (x1 - x0, 0, 0), (0, 0, hz0 - base), 0, (3, 2))
    s.panel((x1, y1, base), (x0 - x1, 0, 0), (0, 0, hz0 - base), 0, (3, 2))
    s.panel((x0, y1, base), (0, y0 - y1, 0), (0, 0, hz0 - base), 0, (2, 2))
    s.panel((x1, y0, base), (0, y1 - y0, 0), (0, 0, hz0 - base), 0, (2, 2))
    s.use(STEEL, CREAM)
    s.panel((x1, y1, hz0), (x0 - x1, 0, 0), (0, 0, top - hz0), 0, (3, 2))
    s.panel((x0, y1, hz0), (0, y0 - y1, 0), (0, 0, top - hz0), 0, (2, 2))
    s.panel((x1, y0, hz0), (0, y1 - y0, 0), (0, 0, top - hz0), 0, (2, 2))
    s.panel((x0, y0, hz0), (hx0 - x0, 0, 0), (0, 0, top - hz0), 0)
    s.panel((hx1, y0, hz0), (x1 - hx1, 0, 0), (0, 0, top - hz0), 0)
    s.panel((hx0, y0, hz1), (hx1 - hx0, 0, 0), (0, 0, top - hz1), 0)
    # Strips where the panels meet.
    s.use(STEEL, WHITE)
    for x in (x0, x1):
        for y in (y0, y1):
            s.box((x - 0.03, y - 0.03, base - 0.02), (x + 0.03, y + 0.03, top), 0.008, grain=2)
    for z in (hz0 - 0.02,):
        s.beam((x0, y0 - 0.012, z), (hx0, y0 - 0.012, z), 0.05, 0.025, (0, -1, 0))
        s.beam((hx1, y0 - 0.012, z), (x1, y0 - 0.012, z), 0.05, 0.025, (0, -1, 0))
        s.beam((x1, y1 + 0.012, z), (x0, y1 + 0.012, z), 0.05, 0.025, (0, 1, 0))
        for x, way in ((x0 - 0.012, -1), (x1 + 0.012, 1)):
            s.beam((x, y0, z), (x, y1, z), 0.05, 0.025, (way, 0, 0))
    # The window: a frame, the inside, a counter of steel.
    for a in (hx0 - 0.02, hx1 - 0.04):
        s.box((a, y0 - 0.03, hz0), (a + 0.06, y0 + 0.06, hz1), 0.006, grain=2)
    s.box((hx0 - 0.02, y0 - 0.03, hz1 - 0.03), (hx1 + 0.02, y0 + 0.06, hz1 + 0.05), 0.006)
    s.use(STEEL, (0.80, 0.77, 0.68))
    s.panel((x0 + 0.04, y1 - 0.05, base), (x1 - x0 - 0.08, 0, 0), (0, 0, top - base - 0.05), 0, (3, 2))
    s.panel((x0 + 0.04, y0 + 0.03, base), (0, y1 - y0 - 0.08, 0), (0, 0, top - base - 0.05), 0)
    s.panel((x1 - 0.04, y1 - 0.05, base), (0, y0 - y1 + 0.08, 0), (0, 0, top - base - 0.05), 0)
    s.panel((x0 + 0.04, y1 - 0.05, top - 0.05), (x1 - x0 - 0.08, 0, 0), (0, y0 - y1 + 0.08, 0), 0)
    s.use(ZINC)
    s.box((hx0 - 0.1, y0 - 0.30, hz0 - 0.03), (hx1 + 0.1, y0 + 0.35, hz0), 0.006, 2)
    for x in (hx0 + 0.1, hx1 - 0.1):
        s.beam((x, y0 - 0.01, hz0 - 0.28), (x, y0 - 0.24, hz0 - 0.04), 0.03, 0.02, (0, -1, 1), 0.003)
    s.use(TIMBER, BARE, 0.0, 0.1)
    for z in (1.42, 1.80):
        s.box((x0 + 0.1, y1 - 0.30, z), (x1 - 0.9, y1 - 0.06, z + 0.025), 0.003)
    bottles(s, x0 + 0.25, y1 - 0.18, 1.445, 11, 0.09)
    bottles(s, x0 + 1.0, y1 - 0.18, 1.825, 8, 0.09)
    s.use(PLASTIC, (0.75, 0.6, 0.3))
    for i in range(4):
        s.lathe([(0.05, 0.0), (0.055, 0.12), (0.045, 0.15), (0.0, 0.15)], 8,
                (x0 + 0.3 + 0.15 * i, y1 - 0.18, 1.825))
    urn(s, hx1 - 0.25, y0 + 0.16, hz0, 0.9)
    urn(s, hx1 - 0.62, y0 + 0.18, hz0, 0.8)
    cups(s, hx1 - 0.35, y0 - 0.16, hz0, 9)
    buns(s, hx0 + 0.42, y0 - 0.08, hz0, 5, 2)
    s.use(PLASTIC, (0.70, 0.16, 0.12))
    s.lathe([(0.03, 0.0), (0.03, 0.13), (0.008, 0.18), (0.0, 0.18)], 7, (hx0 + 0.85, y0 - 0.15, hz0))
    s.use(PLASTIC, (0.86, 0.68, 0.16))
    s.lathe([(0.03, 0.0), (0.03, 0.13), (0.008, 0.18), (0.0, 0.18)], 7, (hx0 + 0.93, y0 - 0.17, hz0))
    # The awning: stripes, and a frill in front.
    ax0, ax1 = hx0 - 0.22, hx1 + 0.22
    ay, az0, az1 = y0 - 1.12, 2.03, 2.40
    parts = 10
    for i in range(parts):
        a, b = ax0 + (ax1 - ax0) * i / parts, ax0 + (ax1 - ax0) * (i + 1) / parts
        s.use(CLOTH, ACCENT if i % 2 else CREAM)
        s.grid([[(a, ay, az0), (b, ay, az0)], [(a, (ay + y0) / 2, (az0 + az1) / 2 - 0.025),
                                               (b, (ay + y0) / 2, (az0 + az1) / 2 - 0.025)],
                [(a, y0 - 0.02, az1), (b, y0 - 0.02, az1)]], both=True, age=np.zeros((3, 2)))
        xs = np.linspace(a, b, 4)
        s.grid([[(x, ay - 0.004, az0 - d) for x, d in zip(xs, (0.11, 0.15, 0.15, 0.11))],
                [(x, ay - 0.004, az0) for x in xs]], both=True, age=[[0.2] * 4, [0.0] * 4])
    s.use(STEEL, WHITE)
    s.tube([(ax0, ay, az0), (ax1, ay, az0)], 0.014, 6, True)
    for x in (ax0 + 0.02, ax1 - 0.02):
        s.tube([(x, ay, az0 - 0.01), (x, y0 - 0.01, az0 - 0.05)], 0.011, 5)
    # The roof with its edge, a flue, and the sign on top.
    s.use(STEEL, BOARD)
    s.box((x0 - 0.16, y0 - 0.20, top), (x1 + 0.16, y1 + 0.12, top + 0.16), 0.01, 3)
    s.use(STEEL, (0.42, 0.43, 0.42))
    s.panel((x0 - 0.1, y0 - 0.14, top + 0.163), (x1 - x0 + 0.2, 0, 0), (0, y1 - y0 + 0.2, 0), 0, (3, 2))
    s.use(ZINC)
    s.lathe([(0.07, 0.0), (0.07, 0.22), (0.11, 0.22), (0.02, 0.30), (0.0, 0.30)], 10,
            (x1 - 0.35, y1 - 0.4, top + 0.14))
    s.use(TIMBER, WHITE, 1.0, 0.1)
    s.sign((hx0 - 0.1, y0 - 0.212, top + 0.005), (hx1 - hx0 + 0.2, 0, 0), (0, 0, 0.15),
           signs.BOXES["edge"], 2)
    s.sign((hx1 + 0.17, y0 - 0.034, 1.12), (0.60, 0, 0), (0, 0, 0.90), signs.BOXES["slate"])
    s.use(TIMBER, BARE, 0.0, 0.1)
    s.box((hx1 + 0.145, y0 - 0.03, 1.095), (hx1 + 0.795, y0 - 0.004, 2.045), 0.004, grain=2)
    # Lamps: a row of bulbs along the awning, one lamp at the slate.
    for i in range(9):
        x = ax0 + 0.1 + (ax1 - ax0 - 0.2) * i / 8
        s.use(STEEL, (0.15, 0.16, 0.17))
        s.box((x - 0.012, ay + 0.03, az0 - 0.03), (x + 0.012, ay + 0.054, az0), 0.002)
        s.use(LAMP, WHITE)
        s.lathe([(0.0, -0.075), (0.026, -0.055), (0.026, -0.04), (0.012, -0.025)], 6, (x, ay + 0.042, az0))
    s.use(LAMP, WHITE)
    s.box((hx0 + 0.2, y0 + 0.5, top - 0.09), (hx1 - 0.2, y0 + 0.6, top - 0.055), 0.01)
    # Two tables, a pot with flowers, a bin.
    table(s, 1.90, -0.95)
    table(s, 1.72, 0.55)
    s.use(PLASTIC, (0.62, 0.34, 0.22))
    s.lathe([(0.12, 0.0), (0.16, 0.24), (0.175, 0.24), (0.175, 0.28), (0.15, 0.28), (0.14, 0.23),
             (0.0, 0.23)], 10, (x0 - 0.22, y0 - 0.15, 0.0))
    for i in range(16):
        a, r = i * 2.4, 0.03 + 0.007 * i
        x, y = x0 - 0.22 + r * np.cos(a), y0 - 0.15 + r * np.sin(a)
        z = 0.42 - 0.6 * r + 0.03 * np.sin(i * 1.7)
        s.use(CLOTH, (0.27, 0.42, 0.2))
        w = 0.05
        s.grid([[(x - w * np.sin(a), y + w * np.cos(a), z - 0.18), (x + w * np.sin(a), y - w * np.cos(a), z - 0.18)],
                [(x + 0.06 * np.cos(a), y + 0.06 * np.sin(a), z), (x + 0.061 * np.cos(a), y + 0.061 * np.sin(a), z)]],
               both=True, age=np.full((2, 2), 0.02))
        if i % 2 == 0:
            s.use(PLASTIC, ((0.85, 0.35, 0.3), (0.93, 0.8, 0.4))[i % 4 // 2])
            s.lathe([(0.0, -0.01), (0.032, 0.005), (0.02, 0.02), (0.0, 0.022)], 6, (x + 0.03 * np.cos(a), y + 0.03 * np.sin(a), z))
    new_bin(s, 1.44, -0.22)
    return s
