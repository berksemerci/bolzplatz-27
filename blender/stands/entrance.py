# SPDX-License-Identifier: GPL-2.0-or-later
"""The way the teams come in: through the corner stand in the north-west, and
the yard of the kiosk outside it.

The way in is made as if it were at the right end of a stand, along x from
where its arm begins, and is then turned round. The yard is in the frame of
the kiosk: who buys something stands at -y.
"""

import numpy as np

import outside
import planks
import plan
from kit import (ACCENT, BARE, BOARD, CLOTH, CONCRETE, LAMP, PLASTIC, PLATE, SHEET, STEEL, TIMBER,
                 WHITE, ZINC, Shape)

## The inner sides of the way in, the middle between them, and how high it is.
WAY = (plan.ARMS["Long"][0] - plan.TUNNEL_WIDTH + 0.14, plan.ARMS["Long"][0] - 0.14)
MIDDLE = sum(WAY) / 2
HEAD = 2.55
FRONT = 1.2


def _floor(s, far):
    wide = WAY[1] - WAY[0]
    s.use(CONCRETE)
    s.panel((WAY[0] - 0.02, 0.0, 0.012), (wide + 0.04, 0, 0), (0, far, 0), 1, (3, 10))
    # A runner in the paint of the team, worn by studs.
    s.use(PLATE, ACCENT)
    s.panel((WAY[0] + 0.45, 0.0, 0.016), (wide - 0.9, 0, 0), (0, far, 0), 1, (2, 10))


def _bulb(s, x, y, z):
    s.use(STEEL, outside.DARK)
    s.box((x - 0.09, y - 0.09, z + 0.03), (x + 0.09, y + 0.09, z + 0.07), 0.006)
    s.use(LAMP, WHITE)
    s.lathe([(0.0, -0.045), (0.05, -0.02), (0.06, 0.03)], 8, (x, y, z))


def _vault(half, y, low, rise, lift=0.0, steps=8):
    return [(MIDDLE + half * u, y, low + rise * (1 - u * u) + lift)
            for u in np.linspace(-1, 1, steps + 1)]


def _arch(s, y0, y1, half, low, rise, stripes=0):
    """A vault over the way in, seen from above and from below."""
    count = stripes or 1
    us = np.linspace(-1, 1, 9)
    for i in range(count):
        ys = np.linspace(y0 + (y1 - y0) * i / count, y0 + (y1 - y0) * (i + 1) / count,
                         2 if stripes else 7)
        if stripes:
            s.use(CLOTH, (ACCENT, WHITE)[i % 2])
        else:
            s.use(SHEET, BOARD)
        uv = [[(half * u, y) for u in us] for y in ys]
        s.grid([_vault(half, y, low, rise) for y in ys], uv)
        s.grid([_vault(half, y, low, rise, -0.012) for y in ys], uv, flip=True)


def of_planks(seed=95):
    """Fence boards on scaffold tubes and an awning over them."""
    s = Shape(seed)
    y0, y1 = FRONT, 4.7
    _floor(s, 5.3)
    half = (WAY[1] - WAY[0]) / 2 + 0.09
    for y in np.linspace(y0 + 0.05, y1 - 0.05, 4):
        for x in (WAY[0] - 0.09, WAY[1] + 0.09):
            planks.pole(s, (x, y, 0.0), (x, y, 2.62), 2)
        s.use(ZINC)
        s.tube(_vault(half, y, 2.62, 0.42), planks.TUBE, 6)
    for x, way in ((WAY[0] - 0.03, 1), (WAY[1] + 0.03, -1)):
        y = y0
        while y < y1 - 0.05:
            wide = min(s.rng.uniform(0.15, 0.2), y1 - y)
            paint, left = (ACCENT, s.rng.uniform(0.7, 0.95)) if s.rng.random() < 0.8 else \
                (BOARD, s.rng.uniform(0.6, 0.9))
            s.use(TIMBER, paint, left, s.rng.uniform(0.2, 0.7))
            top = 2.56 + s.rng.uniform(-0.05, 0.05)
            s.beam((x, y + wide / 2, 0.03), (x, y + wide / 2, top), wide - 0.01, 0.024, (way, 0, 0),
                   0.004, 3)
            y += wide
    _arch(s, y0 - 0.15, y1 + 0.15, half, 2.65, 0.42, 10)
    # Its scalloped edge at both ends.
    for y, back in ((y0 - 0.15, False), (y1 + 0.15, True)):
        line = _vault(half * 1.02, y, 2.65, 0.42, 0.0, 10)
        for i, (p, q) in enumerate(zip(line, line[1:])):
            s.use(CLOTH, (ACCENT, WHITE)[i % 2])
            s.grid([[(p[0] + 0.03, y, p[2] - 0.2), (q[0] - 0.03, y, q[2] - 0.2)], [p, q]], both=True,
                   flip=back, age=[[0.12, 0.12], [0.0, 0.0]])
    for y in (2.0, 3.9):
        _bulb(s, MIDDLE, y, 2.86)
    return s


def of_steel(seed=97):
    """Sheets between frames, and a vault of sheets."""
    s = Shape(seed)
    s.coat = 0.75
    y0, y1 = FRONT, 5.25
    _floor(s, 5.8)
    half = (WAY[1] - WAY[0]) / 2 + 0.09
    for x, way in ((WAY[0], 1), (WAY[1], -1)):
        near, far = (y0, y1) if way > 0 else (y1, y0)
        for z0, z1, paint in ((0.02, 1.15, ACCENT), (1.15, 2.6, BOARD)):
            s.use(SHEET, paint)
            s.panel((x, near, z0), (0, far - near, 0), (0, 0, z1 - z0), 1, (6, 2))
            s.panel((x - way * 0.03, far, z0), (0, near - far, 0), (0, 0, z1 - z0), 1, (6, 2))
        s.use(STEEL, WHITE)
        a, b = sorted((x + way * 0.012, x - way * 0.042))
        s.box((a, y0, 1.12), (b, y1, 1.18), 0.004, 3, 1)
        s.tube([(x + way * 0.042, y0 + 0.2, 0.95), (x + way * 0.042, y1 - 0.2, 0.95)], 0.016, 6, True)
    for y in np.linspace(y0, y1, 4):
        s.use(STEEL, WHITE)
        for x in (WAY[0] - 0.1, WAY[1] + 0.1):
            s.box((x - 0.05, y - 0.05, 0.0), (x + 0.05, y + 0.05, 2.66), 0.006, grain=2, back=False)
        s.tube(_vault(half, y, 2.66, 0.4), 0.035, 6)
    _arch(s, y0 - 0.12, y1 + 0.12, half, 2.69, 0.4)
    for y, back in ((y0 - 0.06, False), (y1 + 0.06, True)):
        # The field over the opening.
        top = _vault(half, y, 2.67, 0.4)
        s.use(STEEL, ACCENT)
        s.grid([[(p[0], y, 2.58) for p in top], top], both=True, flip=back)
    for y in (2.1, 4.2):
        s.use(STEEL, outside.DARK)
        s.box((MIDDLE - 0.32, y - 0.06, 2.92), (MIDDLE + 0.32, y + 0.06, 2.98), 0.006)
        s.use(LAMP, WHITE)
        s.box((MIDDLE - 0.28, y - 0.04, 2.885), (MIDDLE + 0.28, y + 0.04, 2.92), 0.01)
    return s


def under_deck(seed=99):
    """Under the upper tier and through the wall behind it: a proper tunnel."""
    s = Shape(seed)
    s.coat = 0.95
    y0, y1, cuts = FRONT, plan.BACK + 0.55, 12
    _floor(s, y1 + 0.5)
    for x, way in ((WAY[0], 1), (WAY[1], -1)):
        near, far = (y0, y1) if way > 0 else (y1, y0)
        for z0, z1, paint in ((0.0, 0.16, outside.DARK), (0.16, 1.30, ACCENT), (1.30, 1.42, WHITE),
                              (1.42, HEAD + 0.02, BOARD)):
            s.use(STEEL, paint)
            s.panel((x, near, z0), (0, far - near, 0), (0, 0, z1 - z0), 0, (cuts, 1))
        # Its outer side, where the rows leave it bare.
        s.use(SHEET, BOARD)
        s.panel((x - way * 0.13, far, 0.0), (0, near - far, 0), (0, 0, HEAD + 0.12), 1, (6, 2))
        s.use(STEEL, WHITE)
        s.tube([(x + way * 0.042, y0 + 0.3, 0.98), (x + way * 0.042, y1 - 0.3, 0.98)], 0.016, 6, True)
        for y in np.linspace(y0 + 0.5, y1 - 0.5, 5):
            s.tube([(x, y, 0.95), (x + way * 0.042, y, 0.98)], 0.01, 5)
    wide = WAY[1] - WAY[0]
    s.use(STEEL, (0.30, 0.32, 0.34))
    s.panel((WAY[1] + 0.02, y0, HEAD + 0.02), (-wide - 0.04, 0, 0), (0, y1 - y0, 0), 1, (2, cuts))
    s.use(SHEET, BOARD)
    s.panel((WAY[0] - 0.13, y0, HEAD + 0.13), (wide + 0.26, 0, 0), (0, y1 - y0, 0), 1, (2, 6))
    # The frames of its two mouths.
    for y, way in ((y0, -1), (y1, 1)):
        a, b = sorted((y - way * 0.05, y + way * 0.14))
        s.use(STEEL, ACCENT)
        for x in (WAY[0] - 0.07, WAY[1] + 0.07):
            s.box((x - 0.07, a, 0.0), (x + 0.07, b, HEAD + 0.16), 0.012, grain=2, back=False)
        s.box((WAY[0] - 0.16, a - 0.02, HEAD), (WAY[1] + 0.16, b + 0.02, HEAD + 0.36), 0.014)
        s.use(STEEL, WHITE)
        s.box((WAY[0] - 0.18, a - 0.03, HEAD + 0.36), (WAY[1] + 0.18, b + 0.03, HEAD + 0.41), 0.01)
    outside.poster(s, "studs", MIDDLE, HEAD + 0.05, 1.18, True, y1 + 0.135)
    # Bars of light across the ceiling, few enough to leave it dark between them.
    for y in (2.3, 4.3, 6.2):
        s.use(STEEL, outside.DARK)
        s.box((MIDDLE - 0.7, y - 0.07, HEAD - 0.012), (MIDDLE + 0.7, y + 0.07, HEAD + 0.02), 0.004)
        s.use(LAMP, WHITE)
        s.box((MIDDLE - 0.66, y - 0.04, HEAD - 0.03), (MIDDLE + 0.66, y + 0.04, HEAD - 0.012), 0.006)
    # A roof over the mouth towards the street, on two rods.
    b = plan.BACK
    s.use(STEEL, ACCENT)
    s.box((WAY[0] - 0.4, b + 0.05, HEAD + 0.44), (WAY[1] + 0.4, b + 1.75, HEAD + 0.54), 0.02)
    s.use(STEEL, WHITE)
    for x in (WAY[0] - 0.2, WAY[1] + 0.2):
        s.tube([(x, b + 1.5, HEAD + 0.54), (x, b + 0.06, HEAD + 1.5)], 0.018, 6)
    for x in (WAY[0] + 0.3, WAY[1] - 0.3):
        _bulb(s, x, b + 1.2, HEAD + 0.36)
    return s


LOOKS = {"Planks": of_planks, "Steel": of_steel, "Upper": under_deck}


# --- the yard ------------------------------------------------------------------------------

## Where the standing table is, and how high.
TABLE = (1.35, -2.30)
TABLE_TOP = 1.09
## The poles that carry the lights.
POLES = [(2.45, -3.45), (-2.45, -3.5)]


def table(s, x, y, top=TABLE_TOP):
    s.use(ZINC)
    s.lathe([(0.26, 0.0), (0.26, 0.02), (0.05, 0.05), (0.032, 0.08), (0.032, top - 0.04)], 12, (x, y, 0))
    s.use(TIMBER, BARE, 0.0, 0.25)
    s.lathe([(0.0, top - 0.035), (0.33, top - 0.035), (0.345, top - 0.02), (0.345, top), (0.0, top)],
            18, (x, y, 0))


def yard(seed=101):
    """Paving somebody had left, a table to stand at, a bin, and lights on a
    string. A strip before the hatch stays free for those who wait."""
    s = Shape(seed)
    for i in range(-6, 6):
        for j in range(8):
            x, y = i * 0.5 + 0.25, -3.6 + j * 0.5
            if s.rng.random() < 0.05 or (abs(i + 0.5) > 5 and s.rng.random() < 0.35):
                continue
            tone = s.rng.uniform(0.40, 0.56)
            s.use(CONCRETE, (tone, tone * 0.96, tone * 0.88), 1.0)
            z = 0.016 + s.rng.uniform(0.0, 0.012)
            turn, half = s.rng.uniform(-0.8, 0.8), 0.243
            s.put(x, y, 0, turn)
            s.box((-half, -half, -0.02), (half, half, z), 0.008, back=False)
            s.put()
    table(s, *TABLE)
    # What stands on it.
    s.use(PLASTIC, (0.93, 0.92, 0.88))
    for x, y in ((-0.14, 0.08), (0.12, -0.11)):
        s.lathe([(0.026, 0.0), (0.037, 0.09), (0.032, 0.088), (0.03, 0.07), (0.0, 0.07)], 8,
                (TABLE[0] + x, TABLE[1] + y, TABLE_TOP))
    s.use(PLASTIC, (0.72, 0.16, 0.13))
    s.lathe([(0.03, 0.0), (0.03, 0.12), (0.01, 0.16), (0.0, 0.18)], 8,
            (TABLE[0] + 0.02, TABLE[1] + 0.12, TABLE_TOP))
    # The bin.
    s.use(STEEL, BOARD, 0.8)
    s.lathe([(0.2, 0.03), (0.24, 0.08), (0.25, 0.82), (0.27, 0.85), (0.24, 0.85), (0.21, 0.2)], 14,
            (-1.75, -2.75, 0))
    s.use(STEEL, outside.DARK)
    s.lathe([(0.23, 0.62), (0.0, 0.66)], 14, (-1.75, -2.75, 0))
    # Tubs with something green in them, where the yard ends.
    for x, y in ((-2.75, -1.6), (2.62, -2.1)):
        s.use(TIMBER, ACCENT, 0.7, 0.5)
        s.box((x - 0.2, y - 0.45, 0.0), (x + 0.2, y + 0.45, 0.42), 0.01, grain=1, back=False)
        s.use(CLOTH, (0.20, 0.33, 0.13), 1.0, 0.0)
        for k in range(16):
            at = np.array((x + s.rng.uniform(-0.12, 0.12), y + s.rng.uniform(-0.36, 0.36), 0.40))
            a = s.rng.uniform(0, 2 * np.pi)
            out = np.array((np.cos(a), np.sin(a), 0))
            side = np.array((-out[1], out[0], 0)) * 0.05
            tip = at + out * s.rng.uniform(0.08, 0.2) + (0, 0, s.rng.uniform(0.2, 0.42))
            s.grid([[at - side, at + side], [tip - side * 0.2, tip + side * 0.2]], both=True,
                   age=[[0.0, 0.0], [0.1, 0.1]])
    # The lights: from the roof of the kiosk to the poles and back.
    for x, y in POLES:
        s.use(TIMBER, BARE, 0.0, 0.6)
        s.beam((x, y, -0.02), (x, y, 3.05), 0.08, 0.08, (0, -1, 0), 0.008, 3)
        s.use(CONCRETE)
        s.box((x - 0.16, y - 0.16, -0.02), (x + 0.16, y + 0.16, 0.12), 0.015, back=False)
    ends = [np.array(p, float) for p in ((1.9, -0.9, 2.72), (*POLES[0], 3.0), (*POLES[1], 3.0),
                                         (-1.9, -0.9, 2.72))]
    for a, b in zip(ends, ends[1:]):
        long = np.linalg.norm(b - a)
        count = max(4, round(long / 0.55))
        sag = 0.055 * long
        line = [a + (b - a) * t - (0, 0, 4 * sag * t * (1 - t)) for t in np.linspace(0, 1, count + 1)]
        s.use(STEEL, (0.10, 0.10, 0.11))
        s.tube(line, 0.007, 4)
        for p in line[1:-1] if a is not ends[1] else line:
            s.use(STEEL, (0.10, 0.10, 0.11))
            s.lathe([(0.0, -0.045), (0.018, -0.04), (0.018, 0.0)], 6, p)
            s.use(LAMP, WHITE)
            s.lathe([(0.0, -0.12), (0.028, -0.105), (0.034, -0.08), (0.016, -0.045)], 7, p)
    return s
