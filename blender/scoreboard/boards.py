# SPDX-License-Identifier: GPL-2.0-or-later
"""The three scoreboards and what holds them, in the axes of kit.py: x along
the north side, y away from the pitch, z up. A board has its origin in the
middle of its lower edge. What it stands on begins at the ground under that.
What moves or changes on them is drawn by the game (scoreboard_view.gd, which
has the same measures).
"""

import numpy as np

import upper
from kit import (ACCENT, BARE, BOARD, CLOTH, CONCRETE, PLASTIC, RUST, SHEET, STEEL, TIMBER, WHITE,
                 ZINC, Shape)

## Width and height, as SCOREBOARD_SIZES in godot/data/seating.gd.
SIZES = [None, (1.7, 1.1), (3.0, 1.3), (4.4, 1.5)]
## How high the lower edge is for no, one and two tiers behind it, and how high
## the parapet of the third one is above it, and how far behind it.
HEIGHTS = [2.3, 3.0, 3.6]
CHALK_HEIGHT = 0.95
PARAPET = (4.68 - 3.25, 3.7 - 3.55)
BLACK = (0.10, 0.105, 0.11)
CREAM = (0.91, 0.87, 0.76)

## The plates of the second board: the middle of a team, how far apart the
## letters and the figures are, how large they are, and how high their middles.
TEAM = 0.755
LETTER, LETTER_STEP, LETTER_AT = (0.25, 0.35), 0.285, 1.055
FIGURE, FIGURE_STEP, FIGURE_AT = (0.46, 0.72), 0.50, 0.445
## The lamps of the third one: how large their field is and how high its middle.
FIELD, FIELD_AT = (4.18, 1.33), 0.745


def chalkboard():
    s = Shape(301)
    w, h = SIZES[1][0] / 2, SIZES[1][1]
    s.use(TIMBER, BARE, 0.0, 0.45)
    s.panel((w - 0.03, 0.035, 0.03), (-2 * w + 0.06, 0, 0), (0, 0, h - 0.06), 0)
    # The slate itself is drawn by the game, in front of this.
    s.use(PLASTIC, (0.16, 0.18, 0.18))
    s.box((-w + 0.06, -0.002, 0.07), (w - 0.06, 0.03, h - 0.05), 0.003)
    s.use(TIMBER, ACCENT, 0.72, 0.5)
    s.box((-w, -0.045, 0.012), (w, 0.03, 0.095), 0.008, 3)
    s.box((-w, -0.045, h - 0.075), (w, 0.03, h), 0.008, 3)
    for x in (-w, w - 0.08):
        s.box((x, -0.043, 0.02), (x + 0.08, 0.028, h - 0.004), 0.008, 2, grain=2)
    s.use(STEEL, (0.55, 0.55, 0.54))
    for x in (-w + 0.04, w - 0.04):
        for z in (0.055, h - 0.037):
            s.lathe([(0.011, 0.0), (0.008, 0.006), (0.0, 0.008)], 6, (x, -0.05, z))
    # The ledge with the chalk and the rag.
    s.use(TIMBER, BARE, 0.0, 0.35)
    s.box((-w + 0.10, -0.135, 0.0), (w - 0.10, -0.03, 0.022), 0.005)
    s.box((-w + 0.10, -0.145, 0.0), (w - 0.10, -0.130, 0.042), 0.004)
    for x, long, turn, paint in ((-0.42, 0.085, 0.2, WHITE), (-0.30, 0.055, -0.3, WHITE),
                                 (-0.18, 0.07, 0.1, (0.92, 0.79, 0.40))):
        s.use(PLASTIC, paint, 1.0)
        d = np.array((np.cos(turn), np.sin(turn) * 0.4, 0)) * long
        s.tube([np.array((x, -0.085, 0.034)), np.array((x, -0.085, 0.034)) + d], 0.0115, 6, True)
    s.use(CLOTH, (0.62, 0.30, 0.27), 1.0, 0.0)
    rows = []
    for t, (y, z) in enumerate(((-0.05, 0.030), (-0.10, 0.058), (-0.15, 0.052), (-0.165, -0.03),
                                (-0.16, -0.13), (-0.166, -0.20))):
        rows.append([(0.36 + 0.25 * k / 6 + 0.012 * np.sin(t * 1.3 + k),
                      y - 0.012 * np.sin(k * 1.9 + t * 0.4),
                      z + 0.012 * np.cos(k * 2.3) - (0.02 * k / 6 if t > 3 else 0))
                     for k in range(7)])
    s.grid(rows, both=True, flip=True, age=np.zeros((6, 7)))
    return s


def numbers():
    s = Shape(302)
    w, h = SIZES[2][0] / 2, SIZES[2][1]
    # Boards beside each other, nailed on two battens.
    n = 6
    for i in range(n):
        s.use(TIMBER, BOARD, 0.90 - 0.09 * (i * 7 % 3), 0.45)
        z = i * h / n
        s.box((-w + 0.01, -0.012 - 0.004 * (i % 2), z + 0.003),
              (w - 0.01, 0.022, z + h / n - 0.003), 0.005, 2)
    s.use(TIMBER, BARE, 0.0, 0.5)
    for x in (-1.05, 1.05):
        s.box((x - 0.05, 0.022, 0.04), (x + 0.05, 0.075, h - 0.04), 0.006, grain=2)
    s.use(TIMBER, ACCENT, 0.85, 0.4)
    s.box((-w, -0.055, 0.0), (w, 0.03, 0.055), 0.007, 3)
    s.box((-w, -0.055, h - 0.055), (w, 0.03, h), 0.007, 3)
    for x in (-w, w - 0.055):
        s.box((x, -0.053, 0.0), (x + 0.055, 0.028, h), 0.007, 2, grain=2)
    # A sheet on top keeps the rain off.
    s.use(ZINC)
    s.panel((-w - 0.05, -0.13, h + 0.004), (2 * w + 0.1, 0, 0), (0, 0.22, 0.035), 0, (4, 1))
    s.panel((-w - 0.05, -0.13, h - 0.030), (2 * w + 0.1, 0, 0), (0, 0, 0.034), 0, (4, 1))
    s.panel((w + 0.05, -0.13, h), (-2 * w - 0.1, 0, 0), (0, 0.22, 0.031), 0, (4, 1))
    for side in (-1, 1):
        middle = side * TEAM
        # The rail the letters hang from, with a plate for each of them.
        s.use(ZINC)
        s.tube([(middle - 0.46, -0.05, 1.238), (middle + 0.46, -0.05, 1.238)], 0.009, 5)
        for k in (-1, 0, 1):
            x = middle + k * LETTER_STEP
            s.use(PLASTIC, CREAM, 0.9)
            s.box((x - LETTER[0] / 2, -0.064, LETTER_AT - LETTER[1] / 2),
                  (x + LETTER[0] / 2, -0.052, LETTER_AT + LETTER[1] / 2), 0.003)
            s.use(STEEL, (0.5, 0.5, 0.5))
            for dx in (-0.08, 0.08):
                s.box((x + dx - 0.008, -0.070, 1.205), (x + dx + 0.008, -0.044, 1.250), 0.002)
        # The box of the two figures, with an axle for each to turn on.
        x0, x1 = middle - FIGURE_STEP - 0.012, middle + FIGURE_STEP + 0.012
        z0, z1 = FIGURE_AT - FIGURE[1] / 2 - 0.022, FIGURE_AT + FIGURE[1] / 2 + 0.022
        s.use(STEEL, BLACK, 0.95)
        s.box((x0, -0.034, z0), (x1, -0.012, z1), 0.004)
        for a, b in (((x0, z0), (x1, z0 + 0.018)), ((x0, z1 - 0.018), (x1, z1)),
                     ((x0, z0), (x0 + 0.02, z1)),
                     ((x1 - 0.02, z0), (x1, z1)), ((middle - 0.012, z0), (middle + 0.012, z1))):
            s.box((a[0], -0.085, a[1]), (b[0], -0.030, b[1]), 0.004)
        s.use(ZINC)
        for x in (x0 + 0.02, middle - 0.026, middle + 0.012, x1 - 0.034):
            s.box((x, -0.092, FIGURE_AT - 0.03), (x + 0.014, -0.058, FIGURE_AT + 0.03), 0.003)
    # Between the teams.
    s.use(PLASTIC, WHITE, 1.0)
    for z in (0.33, 0.56):
        s.box((-0.045, -0.045, z - 0.045), (0.045, -0.012, z + 0.045), 0.012)
    return s


def lamps():
    s = Shape(303)
    w, h = SIZES[3][0] / 2, SIZES[3][1]
    fw, z0, z1 = FIELD[0] / 2, FIELD_AT - FIELD[1] / 2, FIELD_AT + FIELD[1] / 2
    s.use(STEEL, BOARD, 0.95)
    # The housing: its sides, its back with ribs, and a wide frame.
    s.box((-w, -0.035, 0.0), (w, 0.13, h), 0.012, 3)
    s.use(STEEL, BOARD, 0.95)
    s.box((-w, -0.085, 0.0), (w, -0.03, z0 - 0.004), 0.008, 3)
    s.box((-w, -0.085, z1 + 0.004), (w, -0.03, h), 0.008, 3)
    for x0, x1 in ((-w, -fw - 0.004), (fw + 0.004, w)):
        s.box((x0, -0.085, 0.0), (x1, -0.03, h), 0.008, grain=2)
    # A line of the other paint around the field.
    s.use(STEEL, ACCENT, 1.0)
    for a, b in (((-fw - 0.03, z0 - 0.028), (fw + 0.03, z0 - 0.004)),
                 ((-fw - 0.03, z1 + 0.004), (fw + 0.03, z1 + 0.028)),
                 ((-fw - 0.03, z0 - 0.028), (-fw - 0.004, z1 + 0.028)),
                 ((fw + 0.004, z0 - 0.028), (fw + 0.03, z1 + 0.028))):
        s.box((a[0], -0.092, a[1]), (b[0], -0.080, b[1]), 0.003)
    # The roof: a bent sheet with a lip.
    s.use(ZINC)
    path = [(-0.20, h + 0.005), (-0.20, h + 0.045), (0.06, h + 0.10), (0.19, h + 0.06)]
    for (y0, a), (y1, b) in zip(path, path[1:]):
        s.panel((-w - 0.06, y0, a), (2 * w + 0.12, 0, 0), (0, y1 - y0, b - a), 1, (4, 1), True)
    for side in (-1, 1):
        x = side * (w + 0.06)
        rows = [[(x, y, h - 0.005 if y > -0.1 else h + 0.005), (x, y, z)] for y, z in path[1:]]
        s.grid(rows, both=True)
    # Behind: doors, the box of the cable, and slots for the heat.
    s.use(STEEL, upper.DARK, 0.9)
    for x in (-1.45, 0.0, 1.45):
        s.box((x - 0.55, 0.128, 0.22), (x + 0.55, 0.145, h - 0.22), 0.006)
    s.use(STEEL, (0.62, 0.64, 0.65), 0.9)
    s.box((1.72, 0.13, 0.10), (2.02, 0.26, 0.55), 0.01, grain=2)
    s.use(PLASTIC, (0.07, 0.07, 0.07))
    s.tube([(1.87, 0.20, 0.10), (1.87, 0.20, -0.06), (1.70, 0.16, -0.10), (1.56, 0.12, -0.12)],
           0.016, 5)
    return s


BOARDS = [None, chalkboard, numbers, lamps]


def _cross(s, a, b, y, z0, z1, wide, thick):
    s.beam((a, y, z0), (b, y, z1), wide, thick, (0, -1, 0), 0.004)
    s.beam((a, y + thick + 0.004, z1), (b, y + thick + 0.004, z0), wide, thick, (0, -1, 0), 0.004)


def easel():
    s = Shape(311)
    top = CHALK_HEIGHT + 1.32
    s.use(TIMBER, BARE, 0.0, 0.55)
    for x in (-1, 1):
        s.beam((x * 0.10, 0.075, top), (x * 0.80, -0.02, 0.0), 0.075, 0.04, (0, -1, 0), 0.006, 3)
        # The pegs the board rests on.
        s.tube([(x * 0.55, 0.09, CHALK_HEIGHT - 0.012), (x * 0.55, -0.10, CHALK_HEIGHT - 0.012)],
               0.016, 6, True)
    s.beam((0, 0.115, top - 0.06), (0, 0.86, 0.0), 0.07, 0.04, (0, 1, 0), 0.006, 3)
    s.box((-0.23, 0.05, top - 0.13), (0.23, 0.095, top - 0.04), 0.006)
    s.box((-0.62, 0.045, 0.42), (0.62, 0.075, 0.49), 0.006)
    s.use(STEEL, (0.35, 0.35, 0.35))
    s.tube([(0, 0.05, 0.45), (0.02, 0.28, 0.34), (0, 0.55, 0.46)], 0.006, 4)
    # A brick keeps it where it is.
    s.use(CONCRETE, (0.52, 0.27, 0.20))
    s.put(0.0, 0.80, 0.0, 12)
    s.box((-0.11, -0.13, 0.0), (0.11, -0.03, 0.07), 0.008, back=False)
    return s.put()


def wooden(step, height):
    """Two posts with a prop each: for the first two boards."""
    s = Shape(320 + step)
    w, h = SIZES[step]
    x, thick = (0.58, 0.10) if step == 1 else (1.05, 0.13)
    s.use(TIMBER, BARE, 0.0, 0.6)
    back = 0.075 if step == 2 else 0.035
    for side in (-1, 1):
        s.box((side * x - thick / 2, back, 0.0),
              (side * x + thick / 2, back + thick, height + h - 0.06), 0.01, 5, 2)
        s.beam((side * x, back + thick, height * 0.72), (side * x, back + 0.92, 0.0), thick * 0.75,
               thick * 0.6, (0, 1, 0), 0.007, 2)
    y = back - 0.032
    _cross(s, -x, x, y, height * 0.16, height * 0.80, 0.09, 0.026)
    s.box((-x - 0.1, y - 0.004, height - 0.13), (x + 0.1, back + 0.004, height - 0.03), 0.006, 2)
    s.use(STEEL, (0.42, 0.42, 0.42))
    for side in (-1, 1):
        for z in (height * 0.16, height * 0.80, height - 0.08):
            s.box((side * x - 0.014, y - 0.012, z - 0.014), (side * x + 0.014, y, z + 0.014), 0.004)
    s.use(CONCRETE)
    for side in (-1, 1):
        s.box((side * x - 0.17, back - 0.10, -0.03),
              (side * x + 0.17, back + thick + 0.10, 0.07), 0.015, back=False)
    return s


def steel(height):
    s = Shape(330)
    x, h = 1.56, SIZES[3][1]
    s.use(ZINC, BARE, 0.95)
    for side in (-1, 1):
        s.box((side * x - 0.07, 0.15, 0.06), (side * x + 0.07, 0.29, height + h - 0.05), 0.01, 5, 2)
        s.beam((side * x, 0.27, height * 0.9), (side * x, 0.98, 0.06), 0.08, 0.08, (0, 1, 0),
               0.007, 2)
        # Plates with bolts, and steps to climb up behind.
        for z in (height + 0.18, height + h - 0.28):
            s.box((side * x - 0.14, 0.13, z), (side * x + 0.14, 0.155, z + 0.10), 0.005)
        s.box((side * x - 0.13, 0.09, 0.06), (side * x + 0.13, 0.35, 0.078), 0.004)
    for z in (height - 0.16, height * 0.42):
        s.box((-x, 0.18, z), (x, 0.26, z + 0.08), 0.006, 3)
    for k in range(int((height - 0.5) / 0.3)):
        s.tube([(-x + 0.05, 0.31, 0.5 + 0.3 * k), (-x + 0.36, 0.31, 0.5 + 0.3 * k)], 0.011, 5)
    s.tube([(-x + 0.36, 0.31, 0.4), (-x + 0.36, 0.31, height + 0.25)], 0.014, 5)
    s.use(PLASTIC, (0.07, 0.07, 0.07))
    s.tube([(1.56, 0.12, height - 0.12), (1.60, 0.14, height * 0.6), (1.56, 0.14, 0.05)], 0.016, 5)
    s.use(CONCRETE)
    for side in (-1, 1):
        s.box((side * x - 0.24, 0.0, -0.03), (side * x + 0.24, 0.44, 0.07), 0.018, back=False)
        s.box((side * x - 0.15, 0.84, -0.03), (side * x + 0.15, 1.12, 0.07), 0.018, back=False)
    return s


def hung(step):
    """What holds a board at the parapet, from its lower edge."""
    s = Shape(340 + step)
    h = SIZES[step][1]
    top, back = PARAPET
    x = (0.0, 0.58, 1.05, 1.56)[step]
    y = (0.0, 0.03, 0.07, 0.125)[step]
    s.use(ZINC, BARE, 0.9)
    for side in (-1, 1):
        a = side * x
        # An arm from the board to the wall, and a hook over its top.
        for z in (top - 0.72, min(top - 0.12, h - 0.10)):
            s.box((a - 0.035, y, z - 0.035), (a + 0.035, back + 0.012, z + 0.035), 0.005)
        s.box((a - 0.05, back - 0.012, top - 0.80), (a + 0.05, back + 0.004, top + 0.034),
              0.004, grain=2)
        s.box((a - 0.05, back - 0.012, top + 0.022), (a + 0.05, back + 0.13, top + 0.036), 0.004)
        s.box((a - 0.05, back + 0.118, top - 0.10), (a + 0.05, back + 0.13, top + 0.036),
              0.004, grain=2)
        if h > top - 0.05:
            continue
        s.box((a - 0.022, y - 0.004, h - 0.14), (a + 0.022, y + 0.010, top), 0.003, grain=2)
    return s


def holder(step, reached):
    if reached == 3:
        return hung(step)
    if step == 1 and reached == 0:
        return easel()
    return steel(HEIGHTS[reached]) if step == 3 else wooden(step, HEIGHTS[reached])
