# SPDX-License-Identifier: GPL-2.0-or-later
"""Two tiers: a stand of steel with four rows of plastic seats that another
ground did not want any more, on frames with rails and a proper stair."""

import numpy as np

import plan
from kit import (ACCENT, BARE, BOARD, CONCRETE, PLASTIC, PLATE, SHEET, STEEL, WHITE, ZINC, Shape)
from planks import bucket

ROWS = plan.ROWS[0] + plan.ROWS[1]
END = 4.93
FRONT = plan.edge(ROWS[0])
RAIL = 1.0


def _edges():
    """Where each row begins, and the end of the last."""
    return [plan.edge(row) for row in ROWS] + [END]


def frame(s, x, wide=1.0):
    """A frame across the stand: a slanting beam on posts. `wide` stretches
    it, for the diagonal of a corner."""
    s.use(STEEL, BOARD)
    front, back = FRONT * wide, END * wide
    # As steep as the rows, and just below the back edge of every floor.
    low, high = np.array((x, 1.98 * wide, 0.10)), np.array((x, back - 0.03, 1.558))
    s.beam((x, front + 0.12, 0.06), (x, front + 0.12, ROWS[0][1] - 0.02), 0.05, 0.05, (0, -1, 0), 0.0,
           ends=False)
    s.beam(low, high, 0.06, 0.11, chamfer=0.0, cuts=3)
    s.beam((x, front + 0.1, 0.09), (x, back - 0.03, 0.09), 0.05, 0.05, chamfer=0.0, cuts=3)
    for t in (0.36, 0.70, 0.985):
        p = low + (high - low) * t
        s.beam((x, p[1], 0.06), (x, p[1], p[2] - 0.04), 0.05, 0.05, (0, -1, 0), 0.0, ends=False)
    a, b = low + (high - low) * 0.36, low + (high - low) * 0.70
    s.beam((x, a[1], a[2] - 0.05), (x, b[1], 0.11), 0.035, 0.035, chamfer=0.0, ends=False)
    s.beam((x, b[1], b[2] - 0.05), (x, high[1] - 0.05, 0.11), 0.035, 0.035, chamfer=0.0, ends=False)
    s.use(CONCRETE)
    for y in (front + 0.16, back - 0.16):
        s.box((x - 0.15, y - 0.17, -0.03), (x + 0.15, y + 0.17, 0.065), 0.012, back=False)


def rows(s, cuts=6):
    """Floors of chequered plate, and what is upright between them."""
    h = plan.HALF
    edges = _edges()
    low = 0.0
    for i, row in enumerate(ROWS):
        y0, y1, z = edges[i], edges[i + 1], row[1]
        s.use(PLATE, BARE)
        s.panel((-h, y0, z), (2 * h, 0, 0), (0, y1 - y0 + 0.02, 0), 0, (cuts, 2))
        # Its front edge is folded down and has a line of paint in the aisle.
        s.use(STEEL, BOARD)
        s.panel((-h, y0, z - 0.06), (2 * h, 0, 0), (0, 0, 0.06), 0, (cuts, 1))
        if i:
            s.use(SHEET, BOARD)
            s.panel((-h, y0 + 0.02, low), (2 * h, 0, 0), (0, 0, z - 0.06 - low), 1, (cuts, 1))
            s.panel((h, y0 + 0.024, low), (-2 * h, 0, 0), (0, 0, z - 0.06 - low), 1, (cuts, 1))
        s.use(STEEL, (0.93, 0.79, 0.22))
        s.box((-0.59, y0 - 0.003, z - 0.045), (0.59, y0 + 0.045, z + 0.004), 0.003, back=False)
        # From below.
        s.use(ZINC)
        s.grid([[(-h, y0, z - 0.012), (h, y0, z - 0.012)], [(-h, y1, z - 0.012), (h, y1, z - 0.012)]],
               flip=True)
        low = z


def front(s):
    """A band of paint along the foot of the stand, open where the aisle is."""
    z0, z1 = 0.05, ROWS[0][1] - 0.055
    for side in (-1, 1):
        a, b = sorted((side * 0.62, side * plan.HALF))
        s.use(STEEL, ACCENT)
        s.panel((a, FRONT - 0.012, z0), (b - a, 0, 0), (0, 0, z1 - z0), 0, (3, 1))
        s.use(STEEL, WHITE)
        s.beam((a, FRONT - 0.016, z1 + 0.024), (b, FRONT - 0.016, z1 + 0.024), 0.05, 0.02, (0, -1, 0),
               0.004, 3)


def aisle(s):
    low = 0.0
    for i, row in enumerate(ROWS):
        y, z = plan.edge(row), (low + row[1]) / 2
        s.use(PLATE)
        s.box((-0.58, y - 0.27, z - 0.035), (0.58, y + 0.02, z), 0.004, back=i == 0)
        s.use(STEEL, (0.93, 0.79, 0.22))
        s.box((-0.583, y - 0.274, z - 0.04), (0.583, y - 0.235, z + 0.003), 0.003, back=False)
        s.use(STEEL, BOARD)
        for x in (-0.56, 0.56):
            s.box((x - 0.012, y - 0.26, low), (x + 0.012, y, z - 0.03), 0.0, back=False)
        low = row[1]
    # A rail up its middle.
    s.use(STEEL, WHITE)
    a, b = np.array((0, ROWS[0][0] + 0.02, ROWS[0][1])), np.array((0, ROWS[3][0] - 0.02, ROWS[3][1]))
    up = np.array((0, 0, 0.92))
    knee = [a + up + (0, -0.16, -0.17), a + up + (0, -0.13, -0.04), a + up]
    s.tube([knee[0], knee[1], knee[2], (a + b) / 2 + up, b + up, b + up + (0, 0.1, -0.02),
            b + up + (0, 0.12, -0.14)], 0.021, 7, True)
    for t in (0.0, 0.5, 1.0):
        p = a + (b - a) * t
        floor = max(r[1] for r in ROWS if plan.edge(r) <= p[1])
        s.tube([(0, p[1], floor), p + up], 0.021, 7)
        s.box((-0.05, p[1] - 0.05, floor), (0.05, p[1] + 0.05, floor + 0.008), 0.002, back=False)


def back(s, x0, x1, posts):
    """The rail behind the last row, with a sheet that keeps the wind off."""
    y, z = END - 0.03, ROWS[3][1]
    s.use(STEEL, WHITE)
    for x in posts:
        s.beam((x, y, z - 0.25), (x, y, z + RAIL), 0.045, 0.045, (0, -1, 0), 0.004)
    s.tube([(x, y, z + RAIL + 0.02) for x in np.linspace(x0, x1, 4)], 0.024, 7)
    s.use(STEEL, ACCENT)
    s.panel((x0, y - 0.026, z + 0.16), (x1 - x0, 0, 0), (0, 0, 0.58), 0, (3, 1))
    s.use(SHEET, ACCENT)
    s.panel((x1, y + 0.026, z - 0.3), (x0 - x1, 0, 0), (0, 0, 1.04), 1, (3, 2))


def block(seed=41):
    s = Shape(seed)
    s.coat = 0.5
    for x in plan.frames():
        frame(s, x)
    s.use(STEEL, BOARD)
    for y, z in ((2.72, 0.09), (4.84, 0.09), (4.84, 1.2)):
        s.beam((-plan.HALF, y, z), (plan.HALF, y, z), 0.045, 0.045, chamfer=0.0, cuts=6, ends=False)
    for a, b in ((-6.6, -4.4), (4.4, 6.6)):
        s.use(ZINC)
        s.tube([(a, 4.88, 0.12), (b, 4.88, 1.18)], 0.012, 4)
        s.tube([(a, 4.88, 1.18), (b, 4.88, 0.12)], 0.012, 4)
    rows(s)
    front(s)
    aisle(s)
    back(s, -plan.HALF, plan.HALF, plan.frames())
    bucket(s.put(1.7, 5.25, 0.0, 70), (0.72, 0.16, 0.13))
    s.put()
    return s


def end(right, seed=43):
    """The side of a stand: sheets under the rows, and a rail that climbs
    with them."""
    s = Shape(seed + right)
    s.coat = 0.5
    side = 1 if right else -1
    x = side * plan.HALF
    if right:
        frame(s, x)
        s.use(STEEL, WHITE)
        s.beam((x, END - 0.03, ROWS[3][1] - 0.25), (x, END - 0.03, ROWS[3][1] + RAIL), 0.045, 0.045,
               (0, -1, 0), 0.004)
    out = x + side * 0.045
    edges = _edges()
    for i, row in enumerate(ROWS):
        y0, y1, z = edges[i], edges[i + 1], row[1]
        s.use(SHEET, BOARD)
        a, b = (y0, y1) if right else (y1, y0)
        s.panel((out, a, 0.05), (0, b - a, 0), (0, 0, z - 0.05), 1, (1, 2))
        s.panel((out - side * 0.004, b, 0.05), (0, a - b, 0), (0, 0, z - 0.05), 1)
        # An edge of steel around the sheet.
        s.use(STEEL, ACCENT)
        s.beam((out, y0 - 0.02, z + 0.005), (out, y1 + 0.02, z + 0.005), 0.05, 0.07, chamfer=0.004)
        s.beam((out, y0, (ROWS[i - 1][1] if i else 0.02)), (out, y0, z), 0.05, 0.05, (0, -1, 0), 0.004)
    s.use(STEEL, WHITE)
    first, last = np.array((out, FRONT + 0.06, ROWS[0][1])), np.array((out, END - 0.03, ROWS[3][1]))
    for up in (0.52, 0.98):
        lift = np.array((0, 0, up))
        # It begins a little lower: the camera of a match looks over its foot.
        s.tube([first + lift * 0.84, first + lift * 0.84 + (0, 0.5, 0), last + lift - (0, 0.45, 0), last + lift],
               0.022, 7, True)
    for y, floor, top in ((first[1], first[2], 0.82), (2.72, 0.75, 1.13), (3.62, 1.2, 1.13),
                          (last[1], last[2], 0.98)):
        s.tube([(out, y, floor), (out, y, floor + top)], 0.022, 7, True)
    return s


def things(right, seed=46):
    """What stands beside the end of a stand as long as nothing is built on."""
    s = Shape(seed + right)
    s.coat = 0.5
    if right:
        litter(s.put(plan.HALF + 0.55, 1.9, 0))
    else:
        fire_bucket(s, -plan.HALF - 0.1, 2.95, 1.1)
    s.put()
    return s


def litter(s):
    """A bin on a post."""
    s.use(STEEL, BOARD)
    s.lathe([(0.17, 0.12), (0.2, 0.16), (0.21, 0.72), (0.225, 0.74), (0.2, 0.74), (0.17, 0.2)], 12)
    s.use(ZINC)
    s.tube([(0, 0.235, 0.0), (0, 0.235, 0.95)], 0.022, 6, True)


def fire_bucket(s, x, y, z):
    s.use(PLASTIC, (0.78, 0.12, 0.1))
    s.lathe([(0.02, -0.02), (0.1, 0.0), (0.14, 0.24), (0.15, 0.25), (0.13, 0.25), (0.12, 0.21),
             (0.0, 0.22)], 10, (x - 0.12, y, z - 0.3))
    s.use(ZINC)
    s.tube([(x - 0.12, y - 0.14, z - 0.05), (x - 0.12, y, z + 0.09), (x - 0.12, y + 0.14, z - 0.05)],
           0.004, 4)


def seat():
    """A shell of plastic on a steel arm, from its front edge over the back to
    the rim; the middle of the seat is over the origin, on its floor."""
    s = Shape(47)
    top = plan.SEAT_HEIGHT
    # From the front down edge to the top of the back: how far back, how high.
    line = [(-0.215, top - 0.045), (-0.20, top - 0.006), (-0.05, top - 0.012), (0.10, top - 0.018),
            (0.165, top + 0.02), (0.205, top + 0.13), (0.245, top + 0.33), (0.262, top + 0.345)]
    wide = [0.185, 0.205, 0.215, 0.215, 0.215, 0.21, 0.185, 0.175]
    across = [-1.0, -0.82, 0.0, 0.82, 1.0]
    lift = [-0.03, 0.012, 0.0, 0.012, -0.03]
    rows_ = []
    for (y, z), w in zip(line, wide):
        i = len(rows_)
        a, b = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]
        d = np.array((b[0] - a[0], b[1] - a[1]))
        d /= np.linalg.norm(d)
        # What is to lift a point stands upright on the shell.
        rows_.append([(w * u, y - d[1] * h, z + d[0] * h) for u, h in zip(across, lift)])
    s.use(PLASTIC, WHITE)
    s.grid(rows_)
    s.use(STEEL, (0.16, 0.17, 0.18))
    s.beam((0, 0.24, 0.26), (0, -0.06, top - 0.035), 0.05, 0.03, chamfer=0.0)
    s.beam((0, 0.24, 0.0), (0, 0.24, 0.30), 0.05, 0.04, (0, -1, 0), 0.0)
    return s
