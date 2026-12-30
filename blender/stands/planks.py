# SPDX-License-Identifier: GPL-2.0-or-later
"""The first tier as friends of a team put it up on a weekend: two rows of
scaffold boards on borrowed scaffold tubes, with whatever paint the boards had.
"""

import numpy as np

import plan
from kit import (ACCENT, BARE, BOARD, CLOTH, CONCRETE, PLASTIC, RUST, STEEL, TIMBER, WHITE, ZINC,
                 Shape)

TUBE = 0.0245
THICK = 0.038
## The tubes of a frame: how far back, and how high.
FRONT, MIDDLE, REAR = 1.47, 2.30, 3.10
RAIL = 1.72
## No higher, or the camera of a match has them in the picture.
POLE = 2.46
# Paints of boards that were something else before.
OLD = [((0.50, 0.60, 0.47), 0.55), ((0.36, 0.51, 0.62), 0.5), ((0.80, 0.62, 0.30), 0.45),
       ((0.60, 0.25, 0.19), 0.5), ((0.87, 0.86, 0.81), 0.6), ((0.25, 0.47, 0.47), 0.6)]


def board(s, x0, x1, y, top, wide, seat=False):
    """A scaffold board that lies along the stand."""
    rng = s.rng
    draw = rng.random()
    if draw < (0.5 if seat else 0.2):
        paint, left = (BOARD, rng.uniform(0.45, 0.8)) if draw < 0.2 else OLD[rng.integers(6)]
        s.use(TIMBER, paint, left, rng.uniform(0.2, 0.6))
    else:
        s.use(TIMBER, BARE, 0.0, rng.uniform(0.15, 0.9))
    gap = rng.uniform(0.004, 0.02, 2)
    tilt = rng.uniform(-0.004, 0.002, 2)
    s.beam((x0 + gap[0], y + rng.uniform(-0.008, 0.008), top - THICK / 2 + tilt[0]),
           (x1 - gap[1], y + rng.uniform(-0.008, 0.008), top - THICK / 2 + tilt[1]), wide, THICK,
           (0, 0, 1), 0.006, 2, twist=rng.uniform(-0.03, 0.03), bow=rng.uniform(-0.008, 0.0))


def lengths(s, x0, x1):
    """Cuts a run into boards that end over frames."""
    stops, at = [x0], x0
    while x1 - at > 5.0:
        at = plan.FRAME * round((at + s.rng.choice([2.2, 4.4])) / plan.FRAME)
        if x1 - at < 1.5:
            break
        stops.append(at)
    return list(zip(stops, stops[1:] + [x1]))


def clamp(s, x, y, z):
    s.use(ZINC)
    s.box((x - 0.036, y - 0.036, z - 0.03), (x + 0.036, y + 0.036, z + 0.03), 0.008)


def pole(s, a, b, cuts=1):
    a, b = np.array(a, float), np.array(b, float)
    s.use(RUST if s.rng.random() < 0.22 else ZINC)
    s.tube([a + (b - a) * t for t in np.linspace(0, 1, cuts + 1)], TUBE, 6, True)


def frame(s, x, brace, wide=1.0):
    """`wide` stretches it, for the diagonal of a corner."""
    line = [(y * wide, z) for y, z in ((FRONT, plan.ROWS[0][0][1] - 0.01),
                                       (MIDDLE, plan.ROWS[0][1][1] - 0.01), (REAR, POLE))]
    floor = [z for _, z in plan.ROWS[0]]
    lean = s.rng.uniform(-0.012, 0.012, 3)
    for i, (y, top) in enumerate(line):
        pole(s, (x, y, 0.03), (x + lean[i], y, top), 1 if top < 1 else 3)
        s.use(ZINC)
        s.box((x - 0.07, y - 0.07, 0.022), (x + 0.07, y + 0.07, 0.03), 0.002, back=False)
        s.use(TIMBER, BARE, 0.0, s.rng.uniform(0.3, 0.9))
        s.box((x - 0.19, y - 0.11, -0.02), (x + 0.19, y + 0.11, 0.022), 0.005, back=False)
    # What the boards lie on, clamped beside the uprights.
    beside = x + 0.052
    for z, y0, y1 in ((floor[0] - THICK - TUBE, 1.36, 3.24), (floor[1] - THICK - TUBE, 2.14, 3.26)):
        pole(s, (beside, y0 * wide, z), (beside, y1 * wide, z))
        for y, _ in line:
            if y0 * wide < y < y1 * wide:
                clamp(s, x + 0.026, y, z)
    if brace:
        pole(s, (x - 0.05, (FRONT - 0.05) * wide, 0.08), (x - 0.05, (REAR + 0.1) * wide, 0.95))


def rows(s, x0, x1):
    """Floors and seats from one end of a block to the other."""
    for i, row in enumerate(plan.ROWS[0]):
        start = plan.edge(row) + 0.0
        wide = 0.196
        for k in range(4):
            y = start + 0.10 + k * 0.205
            for a, b in lengths(s, x0, x1):
                board(s, a, b, y, row[1], wide)
        # The seats: two boards on short uprights, one run on each side of the aisle.
        for side in (-1, 1):
            a, b = sorted((side * (plan.AISLE / 2 + 0.03), side * (plan.HALF - 0.02)))
            top = row[1] + plan.SEAT_HEIGHT
            for p, q in lengths(s, a, b):
                board(s, p, q, row[0] - 0.105, top, 0.2, True)
                board(s, p, q, row[0] + 0.105, top, 0.2, True)
            for x in np.linspace(a + 0.12, b - 0.12, 4):
                s.use(TIMBER, BARE, 0.0, s.rng.uniform(0.1, 0.7))
                s.box((x - 0.022, row[0] - 0.17, row[1]), (x + 0.022, row[0] + 0.17, top - THICK),
                      0.004, grain=2, back=False)


def aisle(s):
    """Steps made of beer crates and boards, and a tube to hold on to."""
    floors = [0.0] + [z for _, z in plan.ROWS[0]]
    for i, row in enumerate(plan.ROWS[0]):
        y = plan.edge(row)
        low, high = floors[i], floors[i + 1]
        z = (low + high) / 2
        s.use(TIMBER, BARE, 0.0, 0.25)
        s.beam((-0.52, y - 0.13, z - 0.02), (0.52, y - 0.13, z - 0.02), 0.25, 0.04, chamfer=0.006)
        s.use(TIMBER, BARE, 0.0, 0.6)
        for x in (-0.42, 0.0, 0.42):
            s.box((x - 0.03, y - 0.23, low), (x + 0.03, y - 0.03, z - 0.04), 0.004, grain=1,
                  back=False)
        # A worn line of paint, so that nobody misses the edge.
        s.use(TIMBER, WHITE, 0.62, 0.4)
        s.box((-0.56, y - 0.004, high - 0.03), (0.56, y + 0.05, high + 0.004), 0.003, back=False)


def back(s, x0, x1):
    """Rails behind the upper row, scraps of board on them, and bunting."""
    pole(s, (x0, REAR + 0.05, RAIL), (x1, REAR + 0.05, RAIL), 6)
    pole(s, (x0, REAR + 0.05, 1.28), (x1, REAR + 0.05, 1.28), 6)
    x = x0 + 0.1
    while x < x1 - 1.0:
        long = min(s.rng.uniform(1.4, 3.3), x1 - 0.08 - x)
        paint, left = OLD[s.rng.integers(6)] if s.rng.random() < 0.6 else (BARE, 0.0)
        if s.rng.random() < 0.3:
            paint, left = ACCENT, 0.7
        s.use(TIMBER, paint, left, s.rng.uniform(0.3, 0.9))
        tilt = s.rng.uniform(-0.02, 0.02)
        s.beam((x, REAR + 0.01, 1.46 - tilt), (x + long, REAR + 0.01, 1.46 + tilt),
               s.rng.uniform(0.15, 0.2), 0.024, (0, -1, 0), 0.004, 2, twist=s.rng.uniform(-0.03, 0.03))
        x += long + s.rng.uniform(0.05, 0.9)
    # Bunting from pole to pole.
    for i in range(6):
        a = -plan.HALF + plan.FRAME * i
        b = a + plan.FRAME
        line = []
        for t in np.linspace(0, 1, 8):
            line.append(np.array((a + (b - a) * t, REAR - 0.03, POLE - 0.05 - 0.75 * t * (1 - t))))
        s.use(CLOTH, (0.86, 0.82, 0.7), 1.0, 0.0)
        s.tube(line, 0.006, 3)
        for k in range(7):
            p, q = line[k], line[k + 1]
            m = (p + q) / 2
            p, q = m + (p - m) * 0.78, m + (q - m) * 0.78
            tip = m + np.array((0, -0.01, -0.27))
            s.use(CLOTH, (ACCENT, BOARD, (0.93, 0.91, 0.85))[(k + i) % 3], 1.0, 0.0)
            s.grid([[tip - (0.004, 0, 0), tip + (0.004, 0, 0)], [p, q]], both=True,
                   age=[[0.35, 0.35], [0.0, 0.0]])


def block(seed=31):
    s = Shape(seed)
    for i, x in enumerate(plan.frames()):
        frame(s, x, i % 2 == 0)
    pole(s, (-plan.HALF, FRONT, 0.16), (plan.HALF, FRONT, 0.16), 6)
    pole(s, (-plan.HALF, REAR + 0.05, 0.24), (plan.HALF, REAR + 0.05, 0.24), 6)
    pole(s, (-6.4, REAR + 0.09, 0.1), (-4.6, REAR + 0.09, 1.7), 2)
    pole(s, (4.6, REAR + 0.09, 1.7), (6.4, REAR + 0.09, 0.1), 2)
    rows(s, -plan.HALF, plan.HALF)
    aisle(s)
    back(s, -plan.HALF, plan.HALF)
    # What lies about under and behind it.
    bucket(s.put(-3.5, 3.45, 0.0, 20))
    s.put(2.6, 2.7, 0.0)
    crate(s, 0.0, 0.0)
    s.put()
    for i in range(3):
        s.use(TIMBER, BARE, 0.0, 0.5 + 0.15 * i)
        s.beam((3.4, 3.55 + 0.12 * i, 0.05 + 0.045 * i), (5.9 - 0.3 * i, 3.6 + 0.1 * i, 0.05 + 0.045 * i),
               0.2, 0.038, chamfer=0.005)
    broom(s, -1.6, REAR + 0.12)
    return s


def end(right, seed=32):
    """What closes a stand: the last frame at its right end, and rails that
    keep people from falling off the sides."""
    s = Shape(seed + right)
    side = 1 if right else -1
    x = side * plan.HALF
    if right:
        frame(s, x, True)
    out = x + side * 0.06
    floor = [z for _, z in plan.ROWS[0]]
    pole(s, (out, FRONT, 0.1), (out, FRONT, floor[0] + 0.88), 2)
    pole(s, (out, MIDDLE, 0.1), (out, MIDDLE, floor[1] + 0.98), 2)
    for up in (0.46, 0.84):
        pole(s, (out + side * 0.04, FRONT - 0.12, floor[0] + up),
             (out + side * 0.04, REAR + 0.14, floor[1] + up + 0.1), 2)
    for y, z in ((FRONT, floor[0]), (MIDDLE, floor[1])):
        clamp(s, out + side * 0.02, y, z + 0.82)
    s.use(TIMBER, ACCENT, 0.6, 0.5)
    s.beam((out - side * 0.03, FRONT - 0.1, 0.46), (out - side * 0.03, MIDDLE - 0.02, 0.46), 0.16, 0.024,
           (side, 0, 0))
    s.use(TIMBER, BARE, 0.0, 0.5)
    s.beam((out - side * 0.03, MIDDLE - 0.1, 0.86), (out - side * 0.03, REAR + 0.1, 0.86), 0.16, 0.024,
           (side, 0, 0))
    return s


def things(right, seed=36):
    """What stands beside the end of a stand as long as nothing is built on."""
    s = Shape(seed + right)
    x = plan.HALF if right else -plan.HALF
    if right:
        barrel(s.put(x + 0.62, 2.7, 0.0))
    else:
        # Somebody has left a ladder here.
        s.use(TIMBER, BARE, 0.0, 0.35)
        foot, top = np.array((x - 0.62, 2.2, 0.0)), np.array((x - 0.16, 2.2, 1.72))
        for dy in (0.0, 0.42):
            s.beam(foot + (0, dy, 0), top + (0, dy, 0), 0.07, 0.03, (0, 1, 0))
        for t in np.linspace(0.12, 0.92, 6):
            p = foot + (top - foot) * t
            s.beam(p, p + (0, 0.42, 0), 0.05, 0.022, (1, 0, 0.3))
    return s


# --- things people leave --------------------------------------------------------------

def bucket(s, paint=ACCENT):
    s.use(PLASTIC, paint)
    s.lathe([(0.105, 0.0), (0.145, 0.27), (0.155, 0.27), (0.155, 0.285), (0.138, 0.285),
             (0.105, 0.02), (0.0, 0.02)], 12)
    s.use(ZINC)
    s.tube([(0.15 * np.cos(a), -0.03 - 0.12 * np.sin(a), 0.275 - 0.07 * np.sin(a))
            for a in np.linspace(0, np.pi, 7)], 0.004, 4)


def crate(s, x, y, paint=(0.62, 0.22, 0.16)):
    """A crate for bottles, on its head."""
    s.use(PLASTIC, paint)
    for dy in (-0.145, 0.145):
        s.box((x - 0.2, y + dy - 0.012, 0.0), (x + 0.2, y + dy + 0.012, 0.26), 0.004)
    for dx in (-0.19, 0.19):
        s.box((x + dx - 0.012, y - 0.14, 0.0), (x + dx + 0.012, y + 0.14, 0.26), 0.004)
    for i in range(4):
        s.box((x - 0.19, y - 0.12 + i * 0.075, 0.235), (x + 0.19, y - 0.09 + i * 0.075, 0.25), 0.002)


def broom(s, x, y):
    s.use(TIMBER, BARE, 0.0, 0.2)
    s.tube([(x, y + 0.28, 0.1), (x + 0.1, y, 1.5)], 0.013, 6, True)
    s.box((x - 0.19, y + 0.26, 0.07), (x + 0.19, y + 0.32, 0.105), 0.004)
    s.use(CLOTH, (0.55, 0.42, 0.24), 1.0, 0.0)
    s.box((x - 0.185, y + 0.262, 0.0), (x + 0.185, y + 0.318, 0.075), 0.01, back=False)


def barrel(s):
    """An oil drum that rain water runs into."""
    s.use(RUST, ACCENT)
    s.lathe([(0.285, 0.0), (0.29, 0.02), (0.285, 0.28), (0.297, 0.295), (0.285, 0.31), (0.285, 0.57),
             (0.297, 0.585), (0.285, 0.6), (0.285, 0.86), (0.295, 0.88), (0.28, 0.88), (0.275, 0.72)],
            14)
    s.use(STEEL, (0.05, 0.07, 0.08))
    s.lathe([(0.278, 0.76), (0.0, 0.76)], 14)
    s.put()


def stone(s, x, y, size=(0.4, 0.2, 0.2)):
    s.use(CONCRETE)
    s.box((x - size[0] / 2, y - size[1] / 2, 0), (x + size[0] / 2, y + size[1] / 2, size[2]), 0.012,
          back=False)
