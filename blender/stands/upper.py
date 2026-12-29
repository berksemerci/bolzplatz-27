# SPDX-License-Identifier: GPL-2.0-or-later
"""Three tiers: over the four rows of steel.py a deck with three more, a wall
behind them with a stair outside, and a roof that hangs from masts at the
back, so that nothing stands in anybody's view.
"""

import numpy as np

import outside
import plan
from kit import ACCENT, BOARD, CLOTH, CONCRETE, LAMP, PLATE, SHEET, STEEL, WHITE, ZINC, Shape
from outside import DARK, GREY
from runs import straight

ROWS = plan.ROWS[2]
H = plan.HALF


def _edges():
    return [plan.DECK_FRONT] + [plan.edge(row) for row in ROWS[1:]] + [plan.BACK]


def column(s, x, wide=1.0):
    """What holds the deck and the roof at one place along the stand. `wide`
    stretches it, for the diagonal of a corner."""
    b = (plan.BACK + 0.12) * wide - 0.12
    front, inner = plan.DECK_FRONT * wide, plan.COLUMN * wide
    s.use(STEEL, WHITE)
    s.beam((x, inner, 0.05), (x, inner, 3.9), 0.12, 0.12, (0, -1, 0), 0.008, 3)
    s.beam((x, b + 0.12, 0.05), (x, b + 0.12, plan.MAST), 0.14, 0.14, (0, -1, 0), 0.01, 6)
    # The beam under the rows, and the arm that reaches out to the parapet.
    s.beam((x, b + 0.05, 4.72), (x, front + 0.06, 3.72), 0.09, 0.2, chamfer=0.006, cuts=3)
    s.beam((x, inner, 2.95), (x, front + 0.5, 3.74), 0.07, 0.09, chamfer=0.005)
    s.use(CONCRETE)
    for y in (inner, b + 0.12):
        s.box((x - 0.24, y - 0.24, -0.03), (x + 0.24, y + 0.24, 0.12), 0.015, back=False)
    # The roof: a slender rib over the sheets, held by rods from the mast.
    (y0, z0), (y1, z1) = plan.ROOF_FRONT, plan.ROOF_BACK
    y0, y1 = y0 * wide, y1 * wide
    s.use(STEEL, WHITE)
    s.beam((x, y1, z1 + 0.09), (x, y0 + 0.04, z0 + 0.07), 0.07, 0.15, chamfer=0.006, cuts=3)
    top = (x, b + 0.12, plan.MAST - 0.12)
    for t in (0.10, 0.52):
        y, z = y0 + (y1 - y0) * t, z0 + (z1 - z0) * t + 0.14
        s.tube([top, (x, y, z)], 0.017, 5)
        s.box((x - 0.012, y - 0.05, z - 0.04), (x + 0.012, y + 0.05, z + 0.05), 0.003)
    s.use(ZINC)
    s.box((x - 0.085, b + 0.035, plan.MAST), (x + 0.085, b + 0.205, plan.MAST + 0.02), 0.004)


def deck(s):
    h = H
    edges = _edges()
    low = None
    for i, row in enumerate(ROWS):
        y0, y1, z = edges[i], edges[i + 1], row[1]
        s.use(PLATE)
        s.panel((-h, y0, z), (2 * h, 0, 0), (0, y1 - y0 + 0.02, 0), 0, (6, 2))
        if i:
            s.use(STEEL, GREY)
            s.panel((-h, y0, low), (2 * h, 0, 0), (0, 0, z - low), 0, (6, 1))
            s.use(STEEL, (0.93, 0.79, 0.22))
            s.box((-0.59, y0 - 0.003, z - 0.045), (0.59, y0 + 0.045, z + 0.004), 0.003, back=False)
            s.use(PLATE)
            s.box((-0.58, y0 - 0.27, (z + low) / 2 - 0.035), (0.58, y0 + 0.02, (z + low) / 2), 0.004,
                  back=False)
        low = z
    # The underside: light sheets between the beams.
    s.use(SHEET, GREY)
    y0, y1, z0, z1 = plan.DECK_FRONT, plan.BACK, plan.DECK_UNDER + 0.16, 4.80
    rows = [[(x, y0 + (y1 - y0) * t, z0 + (z1 - z0) * t) for x in np.linspace(-h, h, 7)]
            for t in (0.0, 0.4, 1.0)]
    uv = [[(3.0 * t, x) for x in np.linspace(-h, h, 7)] for t in (0.0, 0.4, 1.0)]
    s.grid(rows, uv, flip=True)
    # The parapet: a wide band of paint with a line of the other one.
    y = plan.DECK_FRONT
    low, top = plan.DECK_UNDER, plan.PARAPET
    s.use(STEEL, BOARD)
    s.panel((-h, y, low + 0.14), (2 * h, 0, 0), (0, 0, top - low - 0.17), 0, (6, 1))
    s.use(STEEL, ACCENT)
    s.panel((-h, y - 0.012, low), (2 * h, 0, 0), (0, 0, 0.15), 0, (6, 1))
    s.panel((-h, y, low), (2 * h, 0, 0), (0, -0.012, 0), 0, (6, 1))
    s.panel((-h, y + 0.05, low), (2 * h, 0, 0), (0, -0.05, 0), 0, (6, 1))
    s.use(STEEL, GREY)
    s.panel((h, y + 0.05, ROWS[0][1]), (-2 * h, 0, 0), (0, 0, top - ROWS[0][1]), 0, (6, 1))
    s.use(STEEL, WHITE)
    s.beam((-h, y + 0.02, top), (h, y + 0.02, top), 0.11, 0.05, chamfer=0.01, cuts=6)
    # Thin joints between its plates.
    s.use(STEEL, DARK)
    for i in range(6):
        x = -h + 2.2 * i
        s.panel((x - 0.004, y - 0.0015, low + 0.15), (0.008, 0, 0), (0, 0, top - low - 0.18))


def back(s):
    """The wall behind a block, and what is on it."""
    outside.wall(s, straight(-H, H))
    outside.aisle_door(s, 0.0)
    for x in (-4.4, 4.4):
        outside.window(s.put(x))
    s.put()
    outside.lamp(s, -4.4, 4.2)


def foot(kind, seed=57):
    """What is at the foot of that wall, beside the stair: something else for
    every block of a stand."""
    s = Shape(seed + kind)
    if kind == 0:
        outside.door(s, -0.55, lit=False)
        outside.vent(s, -5.55)
        outside.poster(s, "lost", -3.35)
    elif kind == 1:
        outside.shutter(s, -4.5)
        outside.meters(s, -2.76)
        outside.poster(s, "buns", -0.5)
    elif kind == 2:
        outside.door(s, -4.5, lit=False, paint=ACCENT)
        outside.poster(s, "rain", -2.84)
        for i in range(3):
            outside.bin(s, -1.25 + 0.68 * i, 0.06 * (i % 2), (-4, 3, 11)[i], i == 1)
    else:
        outside.door(s, -0.55, lit=False)
        for i, name in enumerate(("buns", "rain", "lost")):
            outside.poster(s, name, -5.55 + 1.12 * i)
    return s


def roof(s):
    """Light sheets from the wall out over the parapet."""
    h = H
    (y0, z0), (y1, z1) = plan.ROOF_FRONT, plan.ROOF_BACK
    long = np.hypot(y1 - y0, z1 - z0)
    xs = np.linspace(-h, h, 7)

    def sheet(lift, flip, paint):
        s.use(SHEET, paint)
        rows = [[(x, y0 + (y1 - y0) * t, z0 + (z1 - z0) * t + lift) for x in xs]
                for t in (0.0, 0.5, 1.0)]
        s.grid(rows, [[(long * t, x) for x in xs] for t in (0.0, 0.5, 1.0)], flip=flip)

    sheet(0.0, False, GREY)
    sheet(-0.03, True, (0.90, 0.90, 0.87))
    s.use(STEEL, ACCENT)
    s.beam((-h, y0 - 0.01, z0 - 0.02), (h, y0 - 0.01, z0 - 0.02), 0.20, 0.035, (0, -1, 0), 0.006, 6)
    # Purlins under the sheets, and the gutter behind.
    s.use(STEEL, WHITE)
    for t in (0.16, 0.52, 0.88):
        y, z = y0 + (y1 - y0) * t, z0 + (z1 - z0) * t - 0.075
        s.beam((-h, y, z), (h, y, z), 0.05, 0.08, chamfer=0.0, cuts=6)
    s.use(ZINC)
    s.beam((-h, y1 + 0.05, z1 - 0.03), (h, y1 + 0.05, z1 - 0.03), 0.12, 0.09, chamfer=0.02, cuts=6)
    outside.pipe_down(s, -h + 0.3)
    # Lamps: under the roof, and for the rows below under the deck.
    for x in (-4.4, 0.0, 4.4):
        for y, z in ((4.42, z0 + (z1 - z0) * (4.42 - y0) / (y1 - y0) - 0.16), (4.70, 4.02)):
            s.use(STEEL, GREY)
            s.box((x - 0.62, y - 0.055, z), (x + 0.62, y + 0.055, z + 0.05), 0.005)
            s.use(LAMP, WHITE)
            s.box((x - 0.58, y - 0.035, z - 0.03), (x + 0.58, y + 0.035, z), 0.01)


def rail(s):
    """A rail up the aisle, and one on the parapet where the aisle ends."""
    s.use(STEEL, WHITE)
    a, b = np.array((0, ROWS[0][0] + 0.1, ROWS[0][1])), np.array((0, ROWS[2][0] - 0.1, ROWS[2][1]))
    up = np.array((0, 0, 0.92))
    s.tube([a + up + (0, -0.12, -0.12), a + up, b + up, b + up + (0, 0.1, -0.12)], 0.021, 6, True)
    for p in (a, b):
        s.tube([p, p + up], 0.021, 6)
    y = plan.DECK_FRONT + 0.02
    s.tube([(-0.6, y, plan.PARAPET), (-0.6, y, plan.PARAPET + 0.3), (0.6, y, plan.PARAPET + 0.3),
            (0.6, y, plan.PARAPET)], 0.02, 6)


def flag(s, x):
    """The paints of the team on a pole, without any emblem."""
    foot = np.array((x, plan.BACK + 0.12, plan.MAST))
    s.use(STEEL, WHITE)
    s.tube([foot, foot + (0, 0, 2.3)], [0.026, 0.016], 6)
    s.lathe([(0.0, 2.29), (0.035, 2.32), (0.0, 2.36)], 8, foot)
    long, high = 1.9, 1.2
    for k, paint in enumerate((ACCENT, BOARD)):
        s.use(CLOTH, paint)
        top = 2.24 - k * high / 2
        us = np.linspace(0, 1, 10)
        rows = [[foot + (0.03 + long * u, 0.0, top - high / 2 + high / 2 * v) for u in us]
                for v in (0.0, 0.5, 1.0)]
        s.grid(rows, both=True, age=np.tile(us, (3, 1)))


def block(seed=51):
    s = Shape(seed)
    s.coat = 0.93
    for x in plan.columns():
        column(s, x)
    deck(s)
    back(s)
    roof(s)
    rail(s)
    return s


def end(right, seed=53, flagged=True):
    """The side of the upper tier: a wall under it, glass over it, and the edge
    of the roof."""
    s = Shape(seed + right)
    s.coat = 0.93
    side = 1 if right else -1
    x = side * H
    if right:
        column(s, x)
        if flagged:
            flag(s, x)
    out = x + side * 0.09
    b = plan.BACK
    edges = _edges()
    # Sheets behind the lower rows, where the way in is dark.
    s.use(SHEET, ACCENT)

    def side_panel(y0, y1, z0, z1, paint, cuts=2):
        s.use(SHEET, paint)
        lo, hi = (y0, y1) if right else (y1, y0)
        s.panel((out, lo, z0), (0, hi - lo, 0), (0, 0, z1 - z0), 1, (1, cuts))
        s.panel((out - side * 0.004, hi, z0), (0, lo - hi, 0), (0, 0, z1 - z0), 1, (1, cuts))

    side_panel(plan.COLUMN + 0.06, b + 0.05, 0.06, 2.6, ACCENT, 3)
    side_panel(plan.COLUMN + 0.06, b + 0.05, 2.6, 4.0, BOARD)
    for i, row in enumerate(ROWS):
        z = 3.72 if i == 0 else 4.0
        side_panel(edges[i], edges[i + 1] + (0.05 if i == 2 else 0), z, row[1] + 0.12, BOARD, 1)
        s.use(STEEL, WHITE)
        s.beam((out, edges[i] + (0.05 if i == 0 else -0.03), row[1] + 0.13), (out, edges[i + 1] + 0.03, row[1] + 0.13), 0.05,
               0.06, chamfer=0.004)
    s.use(STEEL, BOARD)
    s.box((min(x, out + side * 0.02), plan.DECK_FRONT - 0.014, plan.DECK_UNDER),
          (max(x, out + side * 0.02), plan.DECK_FRONT + 0.05, plan.PARAPET + 0.02), 0.005, grain=2)
    # Glass against the wind, in a frame.
    s.use(STEEL, WHITE)
    posts = [(3.76, 5.72), (4.60, 6.0), (5.45, 6.3), (6.42, 6.64)]
    floors = [r[1] + 0.14 for r in ROWS] + [ROWS[2][1] + 0.14]
    for (y, top), floor in zip(posts, floors):
        s.beam((out, y, floor), (out, y, top), 0.045, 0.045, (0, -1, 0), 0.004)
    for (p, q), floor in zip(zip(posts[:-1], posts[1:]), floors):
        s.beam((out, p[0], p[1]), (out, q[0], q[1]), 0.045, 0.045, chamfer=0.004)
        s.pane([(out, p[0], floor + 0.02), (out, q[0], floor + 0.02), (out, *q), (out, *p)])
    # The edge of the roof.
    (y0, z0), (y1, z1) = plan.ROOF_FRONT, plan.ROOF_BACK
    s.use(STEEL, ACCENT)
    s.beam((out + side * 0.03, y0 - 0.02, z0 - 0.02), (out + side * 0.03, y1 + 0.1, z1 - 0.02), 0.03, 0.20,
           chamfer=0.006, cuts=2)
    s.use(SHEET, GREY)
    lo, hi = sorted((x, out + side * 0.03))
    s.grid([[(lo, y0, z0), (hi, y0, z0)], [(lo, y1, z1), (hi, y1, z1)]], both=True)
    return s
