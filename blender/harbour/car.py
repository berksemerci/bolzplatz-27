# SPDX-License-Identifier: GPL-2.0-or-later
"""A small car and a van of no make in particular, pointing to positive x.
Imported by build.py."""
import math

import numpy as np


def _skin(kit, stations, across=9):
    """A body from sections along x: (x, half width, bottom, belt, top, how
    much the top draws in, how round it is)."""
    rows = []
    for x, half, low, belt, top, tuck, _ in stations:
        side = [(low, 0.9), (low + 0.09, 0.985), ((low + belt) / 2, 1.0), (belt, 0.975)]
        ring = [(y, half * w) for y, w in side]
        # Over the shoulder to the middle of the top.
        inner = half * tuck
        for t in np.linspace(0.0, 1.0, across - 4)[1:]:
            a = t * math.pi / 2
            k = max(top - belt, 0.0)
            ring.append((belt + k * math.sin(a) ** 0.8, inner + (half * 0.975 - inner) * math.cos(a) ** 0.8))
        ring.append((top + 0.012, 0.0))
        rows.append([(x, y, z) for y, z in ring] + [(x, y, -z) for y, z in ring[-2::-1]])
    kit.surface(rows, flip=True)


def _wheels(kit, axles, half, radius=0.31):
    for x in axles:
        for s in (-1, 1):
            with kit.at(x, radius, s * (half - 0.09), tilt=90 if s > 0 else -90):
                kit.use("rubber")
                kit.turned([(0.2, -0.09), (radius - 0.03, -0.09), (radius, -0.05), (radius, 0.06),
                            (radius - 0.025, 0.095), (0.21, 0.1)], 20)
                kit.use("plain", (0.72, 0.73, 0.74))
                kit.turned([(0.215, 0.09), (0.2, 0.075), (0.17, 0.06), (0.06, 0.085), (0.0, 0.09)], 20)
                kit.use("plain", (0.12, 0.12, 0.13))
                for i in range(7):
                    a = i / 7 * 2 * math.pi
                    with kit.at(math.sin(a) * 0.13, 0.072, math.cos(a) * 0.13, turn=math.degrees(a)):
                        kit.box((-0.022, 0.0, -0.045), (0.022, 0.01, 0.045), 0.0)
                kit.use("plain", (0.05, 0.05, 0.055))
                kit.disc(0.2, -0.08, 16)


def _arches(kit, axles, half, radius=0.36):
    kit.use("plain", (0.07, 0.07, 0.075))
    for x in axles:
        for s in (-1, 1):
            pts = [(x + math.cos(a) * radius, 0.31 + math.sin(a) * radius, s * (half + 0.004))
                   for a in np.linspace(-0.25, math.pi + 0.25, 15)]
            pts.append((x, 0.31, s * (half + 0.004)))
            k = len(pts) - 1
            faces = [[i, i + 1, k] if s > 0 else [i + 1, i, k] for i in range(k - 1)]
            uv = [(pts[i][0], pts[i][1]) for f in faces for i in f]
            kit.add(pts, faces, uv)


def _quad(kit, a, b, c, d):
    """A pane, seen from the side where its corners run counter-clockwise."""
    kit.add([a, b, c, d], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])


def car(kit):
    kit.density = 0.0
    kit.use("plain", (1, 1, 1), "copy")
    half = 0.84
    body = [(-1.93, 0.68, 0.36, 0.62, 0.72, 0.9, 0), (-1.88, 0.77, 0.26, 0.7, 0.88, 0.9, 0),
            (-1.72, 0.82, 0.2, 0.76, 0.95, 0.9, 0), (-1.2, half, 0.19, 0.8, 0.94, 0.92, 0),
            (-0.4, half, 0.18, 0.8, 0.92, 0.92, 0), (0.5, half, 0.18, 0.79, 0.9, 0.92, 0),
            (0.95, half, 0.19, 0.76, 0.92, 0.86, 0), (1.45, 0.82, 0.2, 0.7, 0.85, 0.8, 0),
            (1.75, 0.78, 0.22, 0.6, 0.74, 0.8, 0), (1.9, 0.68, 0.28, 0.5, 0.6, 0.85, 0)]
    _skin(kit, body)
    for x, high, r in ((-1.93, 0.72, 0.36), (1.9, 0.6, 0.28)):
        s = 1 if x > 0 else -1
        pts = [(x, r, 0.61 * s), (x, r, -0.61 * s), (x, high, -0.6 * s), (x, high, 0.6 * s)]
        _quad(kit, *pts)
    # The cabin: glass all round, the roof on pillars.
    roof_y, belt = 1.42, 0.9
    lower = [(-1.74, 0.7), (0.98, 0.7)]
    upper = [(-1.34, 0.56), (0.18, 0.56)]
    (bx, bz), (fx, fz) = lower
    (tbx, tbz), (tfx, tfz) = upper
    kit.use("plain", (0.5, 0, 0), "glass")
    for s in (-1, 1):
        ring = [(bx, belt, s * bz), (fx, belt, s * fz), (tfx, roof_y - 0.04, s * tfz), (tbx, roof_y - 0.04, s * tbz)]
        _quad(kit, *(ring if s > 0 else ring[::-1]))
    _quad(kit, (fx, belt, fz), (fx, belt, -fz), (tfx, roof_y - 0.04, -tfz), (tfx, roof_y - 0.04, tfz))
    _quad(kit, (bx, belt, -bz), (bx, belt, bz), (tbx, roof_y - 0.04, tbz), (tbx, roof_y - 0.04, -tbz))
    kit.use("plain", (1, 1, 1), "copy")
    rows = []
    for x, z, y in ((-1.4, 0.55, roof_y - 0.05), (-1.3, 0.58, roof_y), (-0.6, 0.6, roof_y + 0.035),
                    (0.05, 0.58, roof_y + 0.01), (0.24, 0.55, roof_y - 0.05)):
        rows.append([(x, y - 0.035, z), (x, y, z * 0.9), (x, y + 0.03, 0.0), (x, y, -z * 0.9), (x, y - 0.035, -z)])
    kit.surface(rows, flip=True)
    for s in (-1, 1):
        for a, b, t in (((bx, belt, s * bz), (tbx, roof_y - 0.03, s * tbz), 0.13),
                        ((fx, belt, s * fz), (tfx, roof_y - 0.03, s * tfz), 0.05),
                        ((-0.42, belt, s * 0.705), (-0.44, roof_y - 0.03, s * 0.565), 0.06)):
            kit.beam(a, b, 0.03, t, 0.006, up=(1.0, 0.0, 0.0))
        kit.tube([(tbx, roof_y - 0.03, s * tbz), (tfx, roof_y - 0.03, s * tfz)], 0.022, 5)
        kit.block((0.72, 0.98, s * 0.86), (0.1, 0.12, 0.17), 0.03)
        kit.use("plain", (0.07, 0.07, 0.075))
        kit.box((-1.2, 0.17, s * 0.8), (1.2, 0.26, s * 0.85), 0.01, 0)
        kit.use("iron")
        kit.box((-0.72, 0.79, s * 0.83), (-0.56, 0.815, s * 0.86), 0.006)
        kit.use("plain", (0.95, 0.95, 0.92))
        kit.block((1.74, 0.6, s * 0.6), (0.16, 0.13, 0.26), 0.035)
        kit.use("plain", (0.6, 0.08, 0.06))
        kit.block((-1.87, 0.72, s * 0.63), (0.08, 0.17, 0.2), 0.03)
        kit.use("plain", (1, 1, 1), "copy")
    kit.use("plain", (0.09, 0.09, 0.095))
    kit.box((1.8, 0.24, -0.66), (1.94, 0.4, 0.66), 0.03, 2)
    kit.box((-1.97, 0.24, -0.68), (-1.84, 0.42, 0.68), 0.03, 2)
    kit.use("plain", (0.92, 0.92, 0.9))
    kit.box((1.93, 0.32, -0.24), (1.95, 0.42, 0.24), 0.0)
    kit.box((-1.98, 0.48, -0.24), (-1.93, 0.58, 0.24), 0.0)
    _arches(kit, (-1.2, 1.2), half)
    _wheels(kit, (-1.2, 1.2), half + 0.02)


def van(kit):
    kit.density = 0.0
    half = 0.93
    kit.use("plain", (1, 1, 1), "copy")
    body = [(-2.35, 0.86, 0.32, 1.7, 1.95, 0.9, 0), (-2.3, 0.92, 0.28, 1.75, 2.05, 0.9, 0),
            (-1.4, half, 0.25, 1.8, 2.1, 0.9, 0), (0.5, half, 0.25, 1.8, 2.1, 0.9, 0),
            (0.95, half, 0.25, 1.7, 2.02, 0.88, 0), (1.3, half, 0.25, 1.35, 1.6, 0.88, 0),
            (1.62, 0.92, 0.25, 0.98, 1.16, 0.88, 0), (2.1, 0.88, 0.26, 0.82, 0.98, 0.86, 0),
            (2.3, 0.78, 0.32, 0.66, 0.78, 0.86, 0)]
    _skin(kit, body)
    _quad(kit, (2.3, 0.32, 0.7), (2.3, 0.32, -0.7), (2.3, 0.78, -0.66), (2.3, 0.78, 0.66))
    _quad(kit, (-2.35, 0.32, -0.77), (-2.35, 0.32, 0.77), (-2.35, 1.93, 0.72), (-2.35, 1.93, -0.72))
    kit.use("plain", (0.5, 0, 0), "glass")
    _quad(kit, (1.68, 1.17, 0.74), (1.68, 1.17, -0.74), (1.03, 2.0, -0.7), (1.03, 2.0, 0.7))
    for s in (-1, 1):
        ring = [(0.55, 1.1, s * 0.937), (1.42, 1.1, s * 0.935), (1.02, 1.68, s * 0.915), (0.55, 1.72, s * 0.925)]
        _quad(kit, *(ring if s > 0 else ring[::-1]))
        kit.use("plain", (0.07, 0.07, 0.075))
        kit.box((-2.2, 0.42, s * 0.92), (2.05, 0.56, s * 0.95), 0.01, 0)
        kit.box((-1.6, 1.25, s * 0.925), (0.35, 1.275, s * 0.94), 0.004, 0)
        kit.block((1.25, 1.22, s * 1.02), (0.1, 0.24, 0.16), 0.03)
        kit.box((0.44, 0.45, s * 0.925), (0.455, 1.85, s * 0.937), 0.0)
        kit.use("plain", (0.95, 0.95, 0.92))
        kit.block((2.2, 0.74, s * 0.66), (0.14, 0.16, 0.24), 0.035)
        kit.use("plain", (0.6, 0.08, 0.06))
        kit.block((-2.33, 1.0, s * 0.82), (0.06, 0.34, 0.12), 0.02)
        kit.use("plain", (0.5, 0, 0), "glass")
        pts = [(-2.356, 1.2, s * 0.08), (-2.356, 1.2, s * 0.66), (-2.356, 1.72, s * 0.62), (-2.356, 1.72, s * 0.08)]
        _quad(kit, *(pts if s > 0 else pts[::-1]))
    kit.use("plain", (0.09, 0.09, 0.095))
    kit.box((2.2, 0.28, -0.76), (2.36, 0.5, 0.76), 0.03, 2)
    kit.box((-2.42, 0.28, -0.8), (-2.28, 0.44, 0.8), 0.03, 2)
    _arches(kit, (-1.5, 1.5), half)
    _wheels(kit, (-1.5, 1.5), half + 0.02, 0.33)
