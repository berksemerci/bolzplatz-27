# SPDX-License-Identifier: GPL-2.0-or-later
"""What stands on the market square besides its stalls: the fountain,
pigeons, planters, a post with signs. Imported by market_gathered.py."""
import math

import numpy as np

import homes
import market_plan as p
from market_houses import SAND

WORN = (0.88, 0.84, 0.75)
WATER = (0.88, 0.95, 0.97)


def _stone(kit, profile, sides, wear=0.02, seed=0):
    """A ring of stone that water and hands have rounded: turned, and then
    not quite round."""
    count = len(profile)
    rows = []
    for i, (r, y) in enumerate(profile):
        row = []
        for j in range(sides):
            a = 2 * math.pi * j / sides
            dent = wear * (math.sin(5 * a + seed) + 0.7 * math.sin(11 * a + 2 * seed + i)) * (0 < i < count - 1)
            row.append((math.sin(a) * (r + dent), y + 0.5 * dent, math.cos(a) * (r + dent)))
        rows.append(row)
    kit.surface(rows, closed_u=True)


def _pool(kit, radius, y, sides=28):
    """Water: it shows the sky. Rings run over it where drops fall."""
    kit.use("plain", (0.2, 0.0, 0.0), "glass")
    kit.turned([(radius, y), (0.0, y)], sides)


def fountain(kit):
    """A wide basin, a pillar with two bowls, water that falls from one to
    the other, and two pigeons that drink."""
    R = p.FOUNTAIN_R
    with kit.light(9.0):
        kit.use("concrete", WORN)
        _stone(kit, [(R, p.GROUND - 0.02), (R, 0.1), (R - 0.05, 0.15), (R - 1.0, 0.16)], 40, 0.01)
        _stone(kit, [(R - 0.8, 0.14), (R - 0.78, 0.24), (R - 0.92, 0.3), (R - 0.94, 0.56), (R - 0.82, 0.62),
                     (R - 0.78, 0.7), (R - 0.84, 0.76), (R - 1.12, 0.77), (R - 1.2, 0.72), (R - 1.2, 0.3)], 40,
                     0.012, 1)
    kit.density = 0.0
    # Panels around the basin.
    for i in range(12):
        with kit.at(turn=i * 30 + 15):
            kit.use("concrete", SAND).shade(0.06)
            kit.box((-0.09, 0.24, R - 0.96), (0.09, 0.64, R - 0.84), 0.0, 1)
    _pool(kit, R - 1.18, 0.56)
    with kit.light(8.0):
        kit.use("concrete", WORN)
        _stone(kit, [(0.62, 0.3), (0.62, 0.62), (0.46, 0.72), (0.34, 0.8), (0.27, 1.2), (0.24, 1.7), (0.34, 1.86),
                     (0.5, 1.94), (1.02, 2.08), (1.34, 2.3), (1.38, 2.4), (1.3, 2.43), (1.22, 2.36), (0.9, 2.3)], 24,
               0.008, 2)
        _stone(kit, [(0.3, 2.2), (0.22, 2.5), (0.17, 2.9), (0.2, 3.04), (0.5, 3.14), (0.68, 3.28), (0.7, 3.36),
                     (0.64, 3.38), (0.58, 3.32), (0.3, 3.3)], 18, 0.006, 3)
    with kit.light(0.0):
        # Lobes under the bowl, and a cone on top.
        for i in range(12):
            a = i * math.pi / 6
            kit.use("concrete", WORN)
            kit.tube([(math.sin(a) * r, y, math.cos(a) * r) for r, y in ((0.36, 1.88), (0.75, 1.96), (1.2, 2.16))],
                     [0.05, 0.1, 0.06], 5)
        _pool(kit, 1.24, 2.37, 20)
        _pool(kit, 0.6, 3.335, 14)
        kit.use("concrete", WORN)
        kit.turned([(0.14, 3.2), (0.1, 3.5), (0.15, 3.56), (0.2, 3.72), (0.17, 3.9), (0.08, 4.08), (0.0, 4.14)], 12)
        # Threads of water from the lips of the bowls, and where they fall.
        for count, r0, y0, r1, y1, thick in ((10, 1.36, 2.4, 1.86, 0.57, 0.022), (6, 0.69, 3.36, 0.98, 2.38, 0.015)):
            for i in range(count):
                a = (i + 0.5 * (r0 < 1)) * 2 * math.pi / count
                kit.use("plain", WATER)
                path = [(math.sin(a) * (r0 + (r1 - r0) * t), y0 + 0.02 - (y0 - y1) * t * t,
                        math.cos(a) * (r0 + (r1 - r0) * t))
                        for t in np.linspace(0.0, 1.0, 7)]
                kit.tube(path, [thick, thick, thick * 0.9, thick * 0.8, thick * 0.8, thick, thick * 1.5], 5, caps=False)
                with kit.at(*path[-1]):
                    for r in (0.07, 0.16):
                        kit.turned([(r + 0.015, 0.004), (r, 0.012), (r - 0.015, 0.004)], 9)
    for a, r, y, turn in ((0.5, 1.33, 2.43, 200), (2.1, 2.9, 0.77, 120), (-0.7, 2.9, 0.77, 300), (-1.0, 2.88, 0.77,
            40)):
        with kit.at(math.sin(a) * r, y, math.cos(a) * r):
            pigeon(kit, turn, pecks=a == 0.5)


DOVES = [((0.56, 0.58, 0.63), (0.34, 0.37, 0.44)), ((0.62, 0.64, 0.68), (0.45, 0.48, 0.54)), ((0.9, 0.89, 0.87),
        (0.7, 0.66, 0.62)),
         ((0.48, 0.48, 0.53), (0.3, 0.32, 0.37)), ((0.6, 0.5, 0.44), (0.46, 0.37, 0.33))]


def pigeon(kit, turn=0.0, pecks=False, size=1.0):
    """A pigeon that looks along x, or bends down to peck."""
    body, wing = DOVES[int(kit.rng.integers(5))]
    with kit.at(turn=turn, scale=size):
        kit.density = 0.0
        line = [(-0.15, 0.1, 0.02), (-0.09, 0.115, 0.05), (-0.01, 0.12, 0.066), (0.06, 0.135, 0.058)]
        line += [(0.105, 0.13, 0.034), (0.135, 0.085, 0.028), (0.16, 0.06, 0.026), (0.18, 0.045, 0.008)] if pecks else \
            [(0.095, 0.18, 0.036), (0.105, 0.225, 0.028), (0.12, 0.25, 0.027), (0.15, 0.25, 0.008)]
        kit.use("plain", body)
        kit.surface([[(x, y + math.sin(a) * r, math.cos(a) * r * 0.85) for a in np.linspace(0, 2 * math.pi, 9)[:-1]]
                     for x, y, r in line], closed_u=True, flip=True)
        for s in (-1, 1):
            kit.use("plain", wing)
            kit.surface([[(0.06, 0.175, s * 0.045), (-0.05, 0.165, s * 0.04), (-0.2, 0.11, s * 0.012)],
                         [(0.05, 0.12, s * 0.06), (-0.05, 0.1, s * 0.062), (-0.19, 0.095, s * 0.02)]], flip=s < 0)
            kit.use("plain", (0.78, 0.4, 0.36))
            kit.tube([(0.02, 0.0, s * 0.025), (0.01, 0.07, s * 0.025)], 0.005, 3)
        kit.use("plain", (0.3, 0.3, 0.3))
        tip = (0.185, 0.03) if pecks else (0.18, 0.243)
        kit.tube([(tip[0] - 0.03, tip[1] + 0.008, 0.0), (*tip, 0.0)], [0.008, 0.003], 3)


def flock(kit):
    """Pigeons on the setts where somebody has dropped crumbs."""
    rng = np.random.default_rng(8)
    for x, z, count, spread in ((1.6, -15.9, 6, 0.9), (8.6, -19.9, 5, 0.9), (-13.0, -21.9, 3, 0.7), (25.6, -24.0, 4,
            0.9),
                                (-28.6, -13.5, 5, 0.9), (16.5, 17.4, 4, 1.0), (-4.0, 23.5, 3, 1.0), (29.0, 12.0, 4,
                                0.8)):
        for _ in range(count):
            a, r = rng.uniform(0, 2 * math.pi), spread * math.sqrt(rng.uniform(0.05, 1.0))
            with kit.at(x + math.sin(a) * r, p.GROUND + 0.01, z + math.cos(a) * r * 0.7):
                pigeon(kit, float(rng.uniform(0, 360)), rng.random() < 0.5, float(rng.uniform(0.92, 1.1)))


def planter(kit, wide=1.9, high=0.42):
    """A long trough of stone full of flowers."""
    kit.density = 0.0
    kit.use("concrete", SAND).shade(0.05)
    kit.box((-wide / 2, p.GROUND, -0.3), (wide / 2, high, 0.3), 0.03, 0)
    kit.box((-wide / 2 - 0.04, high - 0.07, -0.34), (wide / 2 + 0.04, high, 0.34), 0.02, 0)
    with kit.at(0.0, high - 0.06, 0.0):
        homes.bed(kit, wide - 0.2, 0.44, 0.3, 0.5)


def round_tub(kit, r=0.52, high=0.62):
    """A round tub of stone with a small bush in it."""
    kit.density = 0.0
    kit.use("concrete", SAND).shade(0.05)
    kit.turned([(r * 0.72, p.GROUND), (r * 0.78, 0.08), (r * 0.66, 0.14), (r * 0.86, high * 0.7), (r, high - 0.06),
                (r, high), (r * 0.86, high), (r * 0.8, high - 0.1), (0.0, high - 0.1)], 16)
    with kit.at(0.0, high - 0.18, 0.0):
        homes.bush(kit, r * 1.05, homes.ROSES[int(kit.rng.integers(4))], 18)

