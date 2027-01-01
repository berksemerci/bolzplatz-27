# SPDX-License-Identifier: GPL-2.0-or-later
"""Signs of wrought iron that show what a house sells or mends, without a
word. Imported by market_houses.py."""
import math

import numpy as np

GOLD = (0.84, 0.66, 0.32)
DARK = (0.24, 0.22, 0.2)


def _line(kit, points, radius=0.02, closed=False):
    kit.tube([(x, y, 0.0) for x, y in points], radius, 5, closed=closed)


def _round(x, y, r, start=0.0, end=2 * math.pi, count=12, squash=1.0):
    return [(x + math.cos(a) * r, y + math.sin(a) * r * squash) for a in np.linspace(start, end, count)]


def _plate(kit, outline, thick=0.02):
    kit.prism(outline, -thick / 2, thick / 2, 0.0, 0)


def _pretzel(kit):
    kit.use("plain", (0.68, 0.4, 0.2))
    t = np.linspace(0.0, 1.0, 26)
    path = []
    for s in t:
        # Two loops and the ends that cross.
        a = (s - 0.5) * 2.0
        path.append((0.2 * math.sin(a * 4.1) * (1.0 - 0.15 * abs(a)), 0.15 - 0.33 * math.cos(a * 2.35) * 0.8
                     if abs(a) < 0.72 else 0.15 - 0.264 * math.cos(0.72 * 2.35) - (abs(a) - 0.72) * 0.75))
    _line(kit, path, 0.034)


def _key(kit):
    kit.use("plain", GOLD)
    _line(kit, _round(0.0, 0.17, 0.1)[:-1], 0.026, True)
    _line(kit, [(0.0, 0.07), (0.0, -0.27)], 0.026)
    for y, long in ((-0.25, 0.13), (-0.17, 0.1)):
        _plate(kit, [(0.0, y - 0.025), (long, y - 0.025), (long, y + 0.025), (0.0, y + 0.025)], 0.03)


def _boot(kit):
    kit.use("plain", (0.5, 0.3, 0.2))
    _plate(kit, [(-0.12, -0.24), (0.21, -0.24), (0.2, -0.13), (0.06, -0.06), (0.05, 0.25), (-0.13, 0.25)], 0.06)
    kit.use("plain", DARK)
    _plate(kit, [(-0.14, -0.28), (0.23, -0.28), (0.23, -0.24), (-0.14, -0.24)], 0.08)


def _fish(kit):
    kit.use("plain", (0.5, 0.62, 0.68))
    body = [(0.24 * math.cos(a) + 0.03, 0.11 * math.sin(a)) for a in np.linspace(-2.6, 2.6, 14)]
    _plate(kit, body, 0.04)
    _plate(kit, [(-0.17, 0.0), (-0.3, -0.13), (-0.26, 0.0), (-0.3, 0.13)], 0.03)
    kit.use("plain", DARK)
    for z in (-0.024, 0.024):
        with kit.at(0.17, 0.03, z, tilt=90):
            kit.turned([(0.018, -0.002), (0.018, 0.002), (0.0, 0.002)], 6)


def _shears(kit):
    kit.use("steel", (0.75, 0.76, 0.76))
    for s in (-1, 1):
        _line(kit, _round(s * 0.09, -0.18, 0.07)[:-1], 0.018, True)
        kit.beam((s * 0.06, -0.12, 0.0), (-s * 0.07, 0.27, 0.0), 0.02, 0.04, 0.0)


def _teapot(kit):
    kit.use("plain", (0.86, 0.82, 0.74))
    _plate(kit, [(-0.15 * math.cos(a), -0.04 + 0.15 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 13)[:-1]][::-1],
           0.06)
    _plate(kit, [(-0.07, 0.11), (0.07, 0.11), (0.02, 0.17), (-0.02, 0.17)], 0.04)
    _line(kit, [(-0.13, 0.03), (-0.23, 0.06), (-0.23, -0.09), (-0.13, -0.11)], 0.018)
    _line(kit, [(0.13, -0.05), (0.2, 0.0), (0.26, 0.1)], 0.022)


def _hat(kit):
    kit.use("plain", (0.26, 0.24, 0.26))
    _plate(kit, [(-0.24, -0.13), (0.24, -0.13), (0.24, -0.08), (0.13, -0.07), (0.15, 0.2), (-0.15, 0.2), (-0.13, -0.07),
                 (-0.24, -0.08)], 0.06)
    kit.use("plain", (1, 1, 1), "accent")
    _plate(kit, [(-0.135, -0.06), (0.135, -0.06), (0.14, 0.0), (-0.14, 0.0)], 0.07)


def _bouquet(kit):
    kit.use("moss", (0.8, 1.0, 0.75))
    _plate(kit, [(-0.03, -0.27), (0.03, -0.27), (0.1, 0.02), (-0.1, 0.02)], 0.05)
    for x, y, tone in ((-0.11, 0.08, (0.85, 0.35, 0.34)), (0.11, 0.08, (0.95, 0.78, 0.36)), (0.0, 0.17, (0.9, 0.6,
            0.68)),
                       (0.0, 0.03, (0.95, 0.92, 0.86))):
        kit.use("plain", tone)
        with kit.at(x, y, 0.0, tilt=90):
            kit.turned([(0.0, -0.05), (0.085, 0.0), (0.0, 0.05)], 8)


DRAWN = {"pretzel": _pretzel, "key": _key, "boot": _boot, "fish": _fish, "shears": _shears, "teapot": _teapot,
         "hat": _hat, "flowers": _bouquet}


def hang(kit, what, out=1.25):
    """An arm of iron with curls, and what it carries in a ring."""
    kit.density = 0.0
    kit.use("iron", (0.55, 0.55, 0.55))
    kit.box((-0.035, -0.3, 0.0), (0.035, 0.62, 0.02), 0.0, 1)
    kit.tube([(0.0, 0.5, 0.0), (0.0, 0.52, out)], 0.018, 5)
    kit.tube([(0.0, -0.22, 0.01), (0.0, 0.0, 0.16), (0.0, 0.16, 0.42), (0.0, 0.48, 0.62)], 0.013, 4)
    curl = [(0.0, 0.3 + math.sin(a) * r, 0.2 + math.cos(a) * r)
            for a, r in zip(np.linspace(0.6, 7.4, 13), np.linspace(0.15, 0.03, 13))]
    kit.tube(curl, 0.009, 4)
    with kit.at(0.0, 0.52, out):
        kit.turned([(0.0, -0.035), (0.035, 0.0), (0.0, 0.07)], 6)
    with kit.at(0.0, -0.02, out - 0.42, turn=90):
        kit.use("iron", (0.55, 0.55, 0.55))
        kit.tube([(x, y, 0.0) for x, y in _round(0.0, 0.0, 0.4, count=19)[:-1]], 0.014, 4, closed=True)
        for s in (-1, 1):
            kit.tube([(s * 0.24, 0.32, 0.0), (s * 0.24, 0.53, 0.0)], 0.008, 3)
        DRAWN[what](kit)
