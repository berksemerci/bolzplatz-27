# SPDX-License-Identifier: GPL-2.0-or-later
"""Benches at the line, and the advertising boards. A bench has its middle
over the origin, on the ground, and is looked at from -y."""

import numpy as np

import plan
import signs
from kit import ACCENT, BARE, BOARD, CONCRETE, STEEL, TIMBER, WHITE, ZINC, Shape
from planks import bucket


def bench(kind, seed=61):
    """The two simple ones: planks on trestles, one of them on stones."""
    s = Shape(seed + kind)
    top, half = plan.SEAT_HEIGHT, plan.BENCH_WIDTH / 2
    paints = [(BARE, 0.0, 0.35), (BOARD, 0.55, 0.5)] if kind == 0 else \
        [((0.36, 0.51, 0.62), 0.45, 0.6), (BARE, 0.0, 0.15)]
    for (paint, left, age), y in zip(paints, (-0.098, 0.098)):
        s.use(TIMBER, paint, left, age)
        s.beam((-half, y, top - 0.022 + 0.004 * kind), (half, y, top - 0.022), 0.185, 0.044, (0, 0, 1),
               0.007, 5, bow=-0.006, twist=0.02)
    if kind == 0:
        for x in (-1.45, 0.0, 1.45):
            s.use(TIMBER, BARE, 0.0, s.rng.uniform(0.2, 0.6))
            s.box((x - 0.035, -0.17, top - 0.11), (x + 0.035, 0.17, top - 0.044), 0.005, grain=1)
            for y in (-1, 1):
                s.beam((x, y * 0.20, -0.02), (x, y * 0.09, top - 0.06), 0.06, 0.045, (1, 0, 0), 0.005)
            s.beam((x + 0.03, -0.155, 0.16), (x + 0.03, 0.155, 0.16), 0.06, 0.02, (1, 0, 0), 0.004)
            s.use(ZINC)
            for y in (-0.13, -0.06, 0.06, 0.13):
                s.box((x - 0.006, y - 0.006, top - 0.002), (x + 0.006, y + 0.006, top + 0.002), 0.002,
                      back=False)
    else:
        for x in (-1.4, 0.05, 1.45):
            s.use(CONCRETE)
            turn = s.rng.uniform(-6, 6)
            for k in range(2):
                s.put(x, 0, 0, turn + 5 * k)
                s.box((-0.11, -0.2, 0.198 * k - 0.01), (0.11, 0.2, 0.198 * (k + 1) - 0.012), 0.012,
                      grain=1, back=False)
            s.put()
    return s


def good_bench(seed=64):
    """Planed, painted, on legs of steel and with a back to lean on."""
    s = Shape(seed)
    top, half = plan.SEAT_HEIGHT, plan.BENCH_WIDTH / 2
    for i in range(3):
        s.use(TIMBER, ACCENT, s.rng.uniform(0.82, 0.93), 0.3)
        y = -0.135 + 0.135 * i
        s.beam((-half, y, top - 0.017), (half, y, top - 0.017), 0.118, 0.034, (0, 0, 1), 0.008, 3)
    for i in range(2):
        s.use(TIMBER, ACCENT, s.rng.uniform(0.82, 0.93), 0.3)
        z = top + 0.21 + 0.15 * i
        y = 0.245 + 0.035 * i
        s.beam((-half, y, z), (half, y, z), 0.118, 0.03, (0, -1, 0.2), 0.008, 3)
    for x in (-1.5, 0.0, 1.5):
        s.use(STEEL, (0.20, 0.22, 0.24))
        s.beam((x, -0.17, 0.0), (x, -0.17, top - 0.034), 0.045, 0.045, (0, -1, 0), 0.004)
        s.beam((x, 0.19, 0.0), (x, 0.305, top + 0.44), 0.045, 0.045, (0, -1, 0), 0.004)
        s.beam((x, -0.19, top - 0.055), (x, 0.23, top - 0.055), 0.045, 0.04, chamfer=0.004)
        s.beam((x, -0.17, 0.12), (x, 0.21, 0.12), 0.03, 0.03, chamfer=0.003)
        s.use(CONCRETE)
        for y in (-0.17, 0.19):
            s.box((x - 0.09, y - 0.09, -0.03), (x + 0.09, y + 0.09, 0.025), 0.01, back=False)
    return s


def advert(number):
    """A painted board whose lower edge stands on the origin; it leans back in
    the game. On its back there are battens."""
    s = Shape(70 + number)
    wide, high = plan.ADVERT_SIZE
    h = wide / 2
    s.use(TIMBER, WHITE, 1.0, 0.2)
    s.sign((-h, 0.0, 0.0), (wide, 0, 0), (0, 0, high), signs.advert_box(number), 4)
    s.use(TIMBER, BARE, 0.0, 0.3)
    s.panel((h, 0.02, 0.0), (-wide, 0, 0), (0, 0, high), 0, (4, 1))
    for z in (0.0, high):
        way = 1 if z else -1
        s.panel((-h, 0 if way > 0 else 0.02, z), (wide, 0, 0), (0, 0.02 * way, 0), 0, (4, 1))
    for x in (-h, h):
        way = 1 if x > 0 else -1
        s.panel((x, 0 if way > 0 else 0.02, 0), (0, 0.02 * way, 0), (0, 0, high))
    for x in (-2.7, 0.0, 2.7):
        s.box((x - 0.03, 0.02, 0.03), (x + 0.03, 0.045, high - 0.03), 0.004, grain=2)
    return s


def advert_feet():
    """What holds a board where there is nothing to lean on: struts behind it
    with a stone on each. It goes with the lean of ADVERT in the game."""
    s = Shape(79)
    lean = np.radians(8.0)
    for x in (-2.55, 2.55):
        s.use(TIMBER, BARE, 0.0, 0.45)
        head = np.array((x + 0.05, 0.03 + np.sin(lean) * 0.78, np.cos(lean) * 0.78))
        s.beam(head, (x + 0.05, 0.62, 0.02), 0.05, 0.03, (1, 0, 0), 0.004)
        s.beam((x + 0.05, 0.02, 0.03), (x + 0.05, 0.68, 0.03), 0.05, 0.03, (1, 0, 0), 0.004)
        s.use(CONCRETE)
        # It lies across the beam, clear of the strut above it.
        s.box((x - 0.13, 0.20, 0.044), (x + 0.23, 0.38, 0.19), 0.012)
    return s
