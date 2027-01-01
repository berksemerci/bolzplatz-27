# SPDX-License-Identifier: GPL-2.0-or-later
"""The picture on the end of the school, as the art class of some year laid it
out of coloured tiles: three fish in a striped sea, birds and a sun. Imported
by school_house.py."""
import math

import numpy as np

import buildings as b

TILE = 0.165
SEA = [(0.3, 0.5, 0.6), (0.4, 0.61, 0.67), (0.53, 0.72, 0.73), (0.35, 0.55, 0.6)]
SKY = [(0.93, 0.89, 0.78), (0.9, 0.86, 0.76), (0.94, 0.91, 0.82)]
RED, ORANGE, YELLOW = (0.77, 0.33, 0.24), (0.89, 0.55, 0.28), (0.94, 0.74, 0.34)
WHITE, INK, GREEN = (0.96, 0.95, 0.9), (0.2, 0.25, 0.3), (0.45, 0.6, 0.38)


def _fish(u, v, x, y, long, way, body, stripe):
    """The colour of a fish at u, v, or nothing. `way`: 1 swims to the right."""
    a, c = (u - x) * way / long, (v - y) / long
    if -0.5 < a < 0.5:
        half = 0.3 * math.sqrt(max(0.0, 1.0 - (a / 0.5) ** 2)) * (1.0 + 0.25 * a)
        if abs(c) < half:
            if math.hypot(a - 0.27, c - 0.06) < 0.055:
                return INK
            if math.hypot(a - 0.27, c - 0.06) < 0.12:
                return WHITE
            if a < 0.14 and (a * 7.0) % 1.0 < 0.42:
                return stripe
            return body
    if -0.8 < a <= -0.42 and abs(c) < 0.05 + (-0.42 - a) * 0.75:
        return stripe if abs(c) > 0.12 else body
    return None


def _bird(u, v, x, y, size):
    a = (u - x) / size
    if abs(a) > 1.0:
        return None
    rise = 0.42 * math.sin(abs(a) * math.pi * 0.8) - 0.1 * abs(a)
    return WHITE if abs((v - y) / size - rise) < 0.17 * (1.0 - 0.72 * abs(a)) + 0.035 else None


def tone(u, v, wide, high):
    """The colour of the picture at u, v, in metres from its lower left."""
    edge = min(u, v, wide - u, high - v)
    if edge < TILE:
        return (0.45, 0.6, 0.64)
    for found in (_fish(u, v, 2.05, 1.95, 2.5, -1, ORANGE, RED), _fish(u, v, 4.95, 1.05, 1.7, 1, YELLOW, WHITE),
                  _fish(u, v, 4.85, 2.35, 1.25, -1, (0.86, 0.6, 0.62), WHITE)):
        if found:
            return found
    water = 3.05 + 0.2 * math.sin(u * 1.9) + 0.09 * math.sin(u * 4.1 + 1.0)
    if v < water:
        # Weed on the ground, a star among it.
        if v < 0.95 and abs(u - 0.75 - 0.13 * math.sin(v * 7.0)) < 0.11:
            return GREEN
        if v < 1.25 and abs(u - 1.2 - 0.13 * math.sin(v * 6.0 + 2.0)) < 0.11:
            return (0.56, 0.69, 0.42)
        if v < 0.8 and abs(u - 3.6 - 0.12 * math.sin(v * 8.0 + 1.0)) < 0.11:
            return GREEN
        band = v + 0.16 * math.sin(u * 1.9) + 0.07 * math.sin(u * 3.3)
        if water - v < 0.18:
            return WHITE
        return SEA[int(band / 0.33) % 4]
    # The sun with its rays.
    x, y = 4.7, 4.75
    far, turn = math.hypot(u - x, v - y), math.atan2(v - y, u - x)
    if far < 0.42:
        return YELLOW
    if far < 0.8:
        return ORANGE
    if far < 0.95:
        return WHITE
    if far < 1.62 - 0.22 * (round(turn / math.pi * 8) % 2) and abs(math.sin(turn * 8)) > 0.62:
        return YELLOW
    for bx, by, size in ((1.5, 5.15, 0.95), (2.75, 4.2, 0.62), (0.95, 4.0, 0.5)):
        found = _bird(u, v, bx, by, size)
        if found:
            return (0.34, 0.47, 0.54) if size != 0.62 else (0.77, 0.45, 0.36)
    return SKY[int(v / 0.5) % 3]


def picture(kit, x0, y0, x1, y1):
    """Lays the tiles on a wall at z 0, in a frame of stone."""
    wide, high = x1 - x0, y1 - y0
    columns, rows = round(wide / TILE), round(high / TILE)
    rng = np.random.default_rng(4)
    with kit.light(7.0):
        kit.use("plaster", (0.85, 0.83, 0.77))
        kit.surface([[(x0, y0, 0.03), (x1, y0, 0.03)], [(x0, y1, 0.03), (x1, y1, 0.03)]])
    with kit.light(0.0):
        kit.use("concrete", b.STONE)
        for a, c, d, e in ((x0 - 0.16, y0 - 0.16, x1 + 0.16, y0), (x0 - 0.16, y1, x1 + 0.16, y1 + 0.16),
                           (x0 - 0.16, y0, x0, y1), (x1, y0, x1 + 0.16, y1)):
            kit.box((a, c, 0.0), (d, e, 0.1), 0.0)
        w, h = wide / columns, high / rows
        for i in range(rows):
            for k in range(columns):
                u, v = (k + 0.5) * w, (i + 0.5) * h
                kit.use("plain", tone(u, v, wide, high)).shade(0.1)
                # Laid by hand: no tile lies quite straight.
                ring = []
                for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    ring.append((x0 + u + sx * (w / 2 - 0.012) + float(rng.uniform(-0.008, 0.008)),
                                 y0 + v + sy * (h / 2 - 0.012) + float(rng.uniform(-0.008, 0.008)), 0.04))
                kit.add(ring, [[0, 1, 2, 3]], [(q[0], q[1]) for q in ring])
