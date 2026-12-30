# SPDX-License-Identifier: GPL-2.0-or-later
"""The back of a stand with three tiers, as those see it who come: a wall of
sheets on a plinth, in both paints of the place, with doors, a stair, windows,
downpipes and what people stick on it. The teams come along here before every
match.
"""

import numpy as np

import plan
import signs
from kit import (ACCENT, BOARD, CONCRETE, GLASS, LAMP, PLASTIC, PLATE, SHEET, STEEL, TIMBER, WHITE, ZINC,
                 BARE)
from runs import band, bar

GREY = (0.80, 0.81, 0.80)
DARK = (0.17, 0.19, 0.21)
PANE = (0.33, 0.42, 0.47)
RED = (0.66, 0.17, 0.13)
## How wide the door at the end of an aisle is, how high, and its floor.
DOOR = (0.55, 2.05)
FLOOR = plan.ROWS[2][2][1]
## The heights where the paint changes: the plinth, the lower paint, the upper
## one, a stripe, and the edge of the roof.
PLINTH, LOWER, STRIPE, OVER, CEILING = 0.42, 2.6, 4.62, 5.22, 7.44
B = plan.BACK
## The outer side of the sheets, and what is fixed to them.
FACE = B + 0.04


def wall(s, run, open_from=1.0, bay=2.2):
    """The wall itself. From `open_from` on it is open below, for the way in."""
    long = run.long(B)
    count = max(1, round(long / bay))
    cuts = max(2, round(run.cuts / count))
    stops = sorted({i / count for i in range(count + 1)} | {open_from})
    stops = [t for i, t in enumerate(stops) if i == 0 or t - stops[i - 1] > 0.02 or t == open_from]
    for t0, t1 in zip(stops, stops[1:]):
        # Some sheets are older than others.
        if t0 < open_from:
            s.use(SHEET, ACCENT, s.rng.uniform(0.66, 0.90))
            band(s, run, (FACE, PLINTH - 0.04), (FACE, LOWER), 1, True, 3, cuts, t0, t1)
        s.use(SHEET, BOARD, s.rng.uniform(0.80, 0.95))
        band(s, run, (FACE, LOWER), (FACE, STRIPE), 1, True, 3, cuts, t0, t1)
        s.use(SHEET, ACCENT, s.rng.uniform(0.80, 0.93))
        band(s, run, (FACE, STRIPE), (FACE, OVER), 1, True, 1, cuts, t0, t1)
        s.use(SHEET, BOARD, s.rng.uniform(0.82, 0.96))
        band(s, run, (FACE, OVER), (FACE, CEILING), 1, True, 3, cuts, t0, t1)
        # A strip over the joint.
        x, y = run.at(t0, FACE + 0.006)
        out = (*run.out(t0), 0)
        for paint, z0, z1 in ((ACCENT, PLINTH, LOWER), (BOARD, LOWER, STRIPE), (BOARD, OVER, CEILING)):
            if t0 < open_from or z0 > PLINTH:
                s.use(STEEL, paint)
                s.beam((x, y, z0), (x, y, z1), 0.08, 0.016, out, 0.004, 3, False)
    inner = max(2, round(long * open_from / 1.1))
    s.use(SHEET, ACCENT)
    band(s, run, (B, 0.06), (B, LOWER), 1, False, 2, inner, 0.0, open_from)
    inner = max(2, round(long / 1.1))
    s.use(SHEET, GREY)
    band(s, run, (B, LOWER), (B, FLOOR - 0.2), 1, False, 3, inner)
    band(s, run, (B, FLOOR), (B, CEILING), 1, False, 3, inner)
    cuts = cuts * count
    s.use(CONCRETE)
    bar(s, run, B + 0.02, B + 0.09, -0.02, PLINTH, 0.015, max(2, round(cuts * open_from)), 0.0, open_from)
    s.use(STEEL, WHITE)
    for z, half in ((LOWER, 0.06), (STRIPE, 0.025), (OVER, 0.025), (CEILING - 0.03, 0.05)):
        bar(s, run, FACE, FACE + 0.03, z - half, z + half, 0.004, cuts)


def window(s, wide=1.3):
    """A band of blind glass in the wall, about the origin."""
    panes = round(wide * 2 / 0.86)
    s.use(STEEL, WHITE)
    s.box((-wide, B + 0.03, 6.30), (wide, B + 0.075, 6.98), 0.006)
    s.use(GLASS, PANE)
    step = (wide * 2 - 0.08) / panes
    for i in range(panes):
        s.panel((wide - 0.06 - step * i, B + 0.0775, 6.36), (-(step - 0.05), 0, 0), (0, 0, 0.56), 0)


def round_window(s, run, angle):
    """As `window`, but it follows a round wall."""
    half = 11.0
    t0, t1 = (angle - half) / 90, (angle + half) / 90
    s.use(STEEL, WHITE)
    bar(s, run, B + 0.03, B + 0.075, 6.30, 6.98, 0.006, 6, t0, t1, True)
    s.use(GLASS, PANE)
    step = (t1 - t0) / 3
    for i in range(3):
        band(s, run, (B + 0.0785, 6.36), (B + 0.0785, 6.92), 0, True, 1, 2,
             t0 + step * (i + 0.04), t0 + step * (i + 0.96))


def pipe_down(s, x):
    y1, z1 = plan.ROOF_BACK
    y = B + 0.13
    s.use(ZINC)
    s.tube([(x, y1 + 0.05, z1 - 0.06), (x, y, z1 - 0.35), (x, y, 0.22), (x, y + 0.14, 0.10)], 0.045, 7)
    for z in (1.4, 3.4, 5.6):
        s.box((x - 0.07, B + 0.05, z), (x + 0.07, y + 0.052, z + 0.04), 0.004)


def lamp(s, x, z=3.05):
    """A lamp on the outside of the wall, for those who come."""
    s.use(STEEL, DARK)
    s.box((x - 0.17, B + 0.04, z + 0.045), (x + 0.17, B + 0.22, z + 0.10), 0.006)
    s.use(LAMP, WHITE)
    s.box((x - 0.14, B + 0.07, z), (x + 0.14, B + 0.19, z + 0.045), 0.012)


def aisle_door(s, x, way=1):
    """The door behind an aisle, and the stair that leads up to it from the
    right, or from the left if `way` is -1."""
    s.put(x)
    wide, high = DOOR
    s.use(STEEL, WHITE)
    for y0, y1 in ((B - 0.035, B - 0.004), (B + 0.044, B + 0.085)):
        for side in (-1, 1):
            a, c = sorted((side * (wide - 0.01), side * (wide + 0.07)))
            s.box((a, y0, FLOOR), (c, y1, FLOOR + high + 0.05), 0.005, grain=2)
        s.box((-wide - 0.07, y0, FLOOR + high), (wide + 0.07, y1, FLOOR + high + 0.07), 0.005)
    for side in (-1, 1):
        m = side * wide / 2
        for y, look in ((B - 0.012, 1), (B + 0.052, -1)):
            s.use(STEEL, ACCENT)
            s.panel((m - look * (wide / 2 - 0.006), y, FLOOR + 0.01), (look * (wide - 0.012), 0, 0),
                    (0, 0, high - 0.02))
            s.use(GLASS, PANE)
            s.panel((m - look * 0.13, y - look * 0.003, FLOOR + 1.2), (look * 0.26, 0, 0), (0, 0, 0.6), 0)
    stair(s, way)
    lamp(s, 0.0, FLOOR + high + 0.115)
    s.put()


def stair(s, way=1):
    """The way up, outside along the wall, to a landing about the origin."""
    near, far = B + 0.24, B + 1.16
    top = FLOOR
    x0, x1 = 6.45, 0.72
    steps = 22

    def block(low, high, *rest):
        a, b = sorted((low[0] * way, high[0] * way))
        s.box((a, *low[1:]), (b, *high[1:]), *rest)

    def at(x, y, z):
        return np.array((x * way, y, z), float)

    s.use(PLATE)
    block((-1.75, near - 0.02, top - 0.05), (x1, far, top), 0.004, 2)
    for i in range(1, steps):
        t = i / steps
        x, z = x0 + (x1 - x0) * t, top * t
        block((x - 0.15, near, z - 0.03), (x + 0.15, far, z), 0.0)
    s.use(STEEL, WHITE)
    slope = at(x1 - x0, 0, top)
    for y in (near - 0.02, far + 0.02):
        a = at(x0 + 0.12, y, 0.0)
        s.beam(a, a + slope, 0.05, 0.2, chamfer=0.005, cuts=3)
        s.beam(at(x1 + 0.02, y, top - 0.08), at(-1.77, y, top - 0.08), 0.05, 0.16, chamfer=0.005)
    # What the landing and the middle of the flight stand on.
    for x, z in ((-1.7, top - 0.1), (0.6, top - 0.1), (3.6, top * 0.5 - 0.12)):
        for y in (near + 0.02, far):
            s.beam(at(x, y, 0.0), at(x, y, z), 0.07, 0.07, (0, -1, 0), 0.005, ends=False)
    s.beam(at(-1.7, far, 0.2), at(0.6, far, top - 0.3), 0.03, 0.03, chamfer=0.0, ends=False)
    s.beam(at(0.6, far, 0.2), at(-1.7, far, top - 0.3), 0.03, 0.03, chamfer=0.0, ends=False)
    # Rails on the outer side, and around the landing.
    outer = at(x0 + 0.12, far + 0.02, 0.0)
    for up in (0.5, 0.98):
        lift = np.array((0, 0, up))
        s.tube([outer + lift, outer + slope + lift, at(-1.75, far + 0.02, top + up),
                at(-1.75, near, top + up)], 0.02, 6)
    for t in np.linspace(0.02, 0.98, 6):
        p = outer + slope * t
        s.tube([p, p + (0, 0, 0.98)], 0.018, 5)
    for x, y in ((-0.5, far + 0.02), (-1.75, far + 0.02), (-1.75, near)):
        s.tube([at(x, y, top), at(x, y, top + 0.98)], 0.018, 5)
    s.use(CONCRETE)
    block((x0 - 0.25, near - 0.05, -0.03), (x0 + 0.35, far + 0.08, 0.05), 0.012)


# --- at the foot of the wall, about the origin ------------------------------------------

def door(s, x=0.0, wide=0.95, high=2.12, paint=BOARD, lit=True):
    """Two leaves of steel in a frame."""
    s.use(STEEL, WHITE)
    for side in (-1, 1):
        a, c = sorted((x + side * wide, x + side * (wide + 0.09)))
        s.box((a, B, 0.0), (c, B + 0.13, high + 0.09), 0.008, grain=2)
    s.box((x - wide, B, high), (x + wide, B + 0.13, high + 0.09), 0.008)
    for side in (-1, 1):
        m = x + side * wide / 2
        s.use(STEEL, paint, 0.82)
        s.box((m - wide / 2 + 0.006, B, 0.03), (m + wide / 2 - 0.006, B + 0.10, high), 0.008, grain=2)
        for z0, z1 in ((0.22, 0.92), (1.14, 1.96)):
            s.box((m - wide / 2 + 0.12, B + 0.09, z0), (m + wide / 2 - 0.12, B + 0.112, z1), 0.01, grain=2)
        s.use(ZINC)
        s.box((m - wide / 2 + 0.02, B + 0.10, 0.05), (m + wide / 2 - 0.02, B + 0.106, 0.18), 0.0)
        s.tube([(x + side * 0.09, B + 0.10, 0.96), (x + side * 0.09, B + 0.15, 0.96),
                (x + side * 0.09, B + 0.15, 1.12), (x + side * 0.09, B + 0.10, 1.12)], 0.011, 5)
    s.use(CONCRETE)
    s.box((x - wide - 0.15, B, -0.02), (x + wide + 0.15, B + 0.42, 0.03), 0.01)
    if lit:
        lamp(s, x, high + 0.62)


def shutter(s, x=0.0, wide=1.15, high=2.3):
    """A shutter of slats, for the roller and the lines machine."""
    s.use(STEEL, (0.60, 0.62, 0.61), 0.8)
    count = 14
    rows, uv = [], []
    for k in range(count):
        z = 0.03 + (high - 0.03) * k / count
        step = (high - 0.03) / count
        for y, dz in ((B + 0.062, 0.0), (B + 0.082, step * 0.45), (B + 0.062, step * 0.999)):
            rows.append([(x + wide, y, z + dz), (x - wide, y, z + dz)])
            uv.append([(0.0, z + dz), (2 * wide, z + dz)])
    s.grid(rows, uv)
    s.use(STEEL, ACCENT)
    s.box((x - wide - 0.02, B, high - 0.02), (x + wide + 0.02, B + 0.30, high + 0.24), 0.02)
    s.use(STEEL, WHITE)
    for side in (-1, 1):
        a, c = sorted((x + side * (wide - 0.01), x + side * (wide + 0.10)))
        s.box((a, B, 0.0), (c, B + 0.13, high + 0.24), 0.008, grain=2)
    s.use(CONCRETE)
    s.box((x - wide - 0.1, B, -0.02), (x + wide + 0.1, B + 0.5, 0.025), 0.01)


def vent(s, x=0.0, z=1.75, wide=0.45, high=0.42):
    """Slats in front of something dark."""
    s.use(STEEL, DARK)
    s.box((x - wide, B + 0.03, z), (x + wide, B + 0.055, z + high), 0.0)
    s.use(STEEL, WHITE)
    for z0, z1 in ((z - 0.05, z), (z + high, z + high + 0.05)):
        s.box((x - wide - 0.05, B + 0.03, z0), (x + wide + 0.05, B + 0.085, z1), 0.006)
    for side in (-1, 1):
        a, c = sorted((x + side * wide, x + side * (wide + 0.05)))
        s.box((a, B + 0.03, z), (c, B + 0.085, z + high), 0.006, grain=2)
    s.use(ZINC)
    for k in range(5):
        at = z + high * (k + 0.5) / 5
        s.beam((x - wide, B + 0.066, at), (x + wide, B + 0.066, at), 0.07, 0.006, (0, 0.8, 0.6), 0.0)


def meters(s, x=0.0, z=0.85):
    """Two boxes that hum, and their pipe into the ground."""
    s.use(STEEL, GREY, 0.75)
    s.box((x - 0.30, B + 0.03, z), (x + 0.12, B + 0.26, z + 0.72), 0.012, back=True)
    s.box((x + 0.18, B + 0.03, z + 0.18), (x + 0.48, B + 0.20, z + 0.60), 0.012, back=True)
    s.use(ZINC)
    s.tube([(x - 0.09, B + 0.13, z), (x - 0.09, B + 0.13, 0.0)], 0.03, 6)
    s.tube([(x + 0.33, B + 0.12, z + 0.18), (x + 0.33, B + 0.12, 0.0)], 0.018, 5)
    s.use(STEEL, (0.93, 0.79, 0.22))
    s.panel((x + 0.0, B + 0.262, z + 0.40), (-0.18, 0, 0), (0, 0, 0.16), 0)


def bin(s, x, out, turn, open_=False):
    """A bin on two wheels, its lid shut or thrown back against the wall."""
    was = s.at
    s.put(x, B + 0.52 + out, 0.0, turn)
    paint = (0.20, 0.27, 0.25)
    s.use(PLASTIC, paint, 0.9)
    s.beam((0, 0, 1.0), (0, 0, 0.06), 0.56, 0.64, (0, 1, 0), 0.03, narrow=0.82)
    s.box((-0.30, -0.35, 0.96), (0.30, 0.35, 1.02), 0.012)
    if open_:
        s.beam((0, -0.34, 1.03), (0, -0.44, 1.60), 0.58, 0.035, (0, 1, 0), 0.012)
    else:
        s.beam((0, -0.36, 1.075), (0, 0.37, 1.04), 0.60, 0.05, (0, 0, 1), 0.02)
    s.tube([(-0.24, -0.41, 0.98), (0.24, -0.41, 0.98)], 0.016, 5)
    s.use(PLASTIC, DARK, 0.9)
    for side in (-1, 1):
        s.tube([(side * 0.22, -0.27, 0.1), (side * 0.29, -0.27, 0.1)], 0.1, 10, True)
    s.at = was


def poster(s, name, x=0.0, z=0.98, wide=0.92, turned=False, y=None):
    """A poster on a board. `turned`: this part is turned round afterwards, and
    nobody wants to read from right to left."""
    left, top, right, bottom = signs.BOXES[name]
    _, _, w, h = signs.PLACES[name]
    high = wide * h / w
    y = B + 0.05 if y is None else y
    s.use(TIMBER, BARE, 0.0, 0.7)
    s.box((x - wide / 2 - 0.05, y, z - 0.05), (x + wide / 2 + 0.05, y + 0.025, z + high + 0.05), 0.006)
    s.use(TIMBER, WHITE)
    s.sign((x + wide / 2, y + 0.028, z), (-wide, 0, 0), (0, 0, high),
           (right, top, left, bottom) if turned else (left, top, right, bottom))
