# SPDX-License-Identifier: GPL-2.0-or-later
"""A tower mill: a round tower of whitewashed brick with a gallery, a cap of
boards and four sails, which the game turns. Imported by gathered.py. It
faces positive z."""
import math

import numpy as np

import buildings as b
import homes

FOOT, NECK, HIGH = 3.9, 2.5, 13.2
STAGE = 5.0
## Where the shaft carries the sails: height and distance from the middle.
HUB = (HIGH + 1.25, NECK + 1.75)
REACH = 7.6
OAK = (0.62, 0.52, 0.42)


def _radius(y):
    return FOOT + (NECK - FOOT) * y / HIGH


def _on_wall(kit, turn, y):
    """At the skin of the tower, looking out."""
    lean = math.degrees(math.atan2(FOOT - NECK, HIGH))
    a = math.radians(turn)
    r = _radius(y)
    return kit.at(math.sin(a) * r, y, math.cos(a) * r, turn=turn, tilt=-lean)


def tower(kit):
    kit.density = 0.0
    kit.use("plain", (0.16, 0.16, 0.16))
    kit.turned([(FOOT + 0.12, -0.1), (_radius(1.0) + 0.12, 1.0), (_radius(1.05), 1.06)], 32)
    kit.use("plaster", (1, 1, 1), "wall")
    rows = np.linspace(1.0, HIGH, 13)
    for low, top in zip(rows, rows[1:]):
        kit.turned([(_radius(low), low), (_radius(top), top)], 32)
    kit.use("plain", homes.WHITE)
    kit.turned([(NECK + 0.0, HIGH - 0.4), (NECK + 0.2, HIGH - 0.3), (NECK + 0.2, HIGH), (NECK - 0.3, HIGH)], 32)
    # The gallery, from which the sails are set.
    waist, edge = _radius(STAGE), _radius(STAGE) + 1.55
    count = 40
    for i in range(count):
        a, c = i * math.tau / count, (i + 0.94) * math.tau / count
        kit.use("timber", (0.7, 0.62, 0.52)).shade(0.12)
        ring = [(math.sin(t) * r, y, math.cos(t) * r) for y in (STAGE - 0.07, STAGE)
                for r, t in ((waist - 0.1, a), (edge, a), (edge, c), (waist - 0.1, c))]
        kit.faceted(ring, [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6]], 2)
    sides = 16
    for i in range(sides):
        a, c = i * math.tau / sides, (i + 1) * math.tau / sides
        at = lambda r, y, t: (math.sin(t) * r, y, math.cos(t) * r)
        kit.use("timber", OAK)
        kit.beam(at(_radius(STAGE - 1.7), STAGE - 1.7, a), at(edge - 0.15, STAGE - 0.12, a), 0.13, 0.15, 0.0)
        kit.beam(at(waist - 0.1, STAGE - 0.14, a), at(edge, STAGE - 0.14, a), 0.12, 0.14, 0.0)
        kit.use("plain", homes.WHITE)
        kit.beam(at(edge - 0.08, STAGE - 0.1, a), at(edge - 0.08, STAGE + 1.02, a), 0.08, 0.08, 0.0)
        for y, thick in ((STAGE + 1.0, 0.09), (STAGE + 0.55, 0.055)):
            kit.beam(at(edge - 0.08, y, a), at(edge - 0.08, y, c), 0.06, thick, 0.0)
    # Doors and windows.
    for turn, y, tall in ((0, 0.0, 2.3), (90, STAGE, 1.9), (-90, STAGE, 1.9)):
        with _on_wall(kit, turn, y):
            kit.use("plain", homes.WHITE)
            homes.casing(kit, -0.57, 0.05, 0.57, tall, -0.2, 0.15, 0.33)
            kit.use("plain", (0.8, 0.8, 0.8), "copy")
            for i in range(6):
                kit.box((-0.57 + i * 0.19 + 0.004, 0.05, 0.05), (-0.38 + i * 0.19 - 0.004, tall, 0.12), 0.0, 1)
            kit.use("iron")
            for h in (0.4, tall - 0.4):
                kit.box((-0.52, h, 0.12), (0.4, h + 0.06, 0.135), 0.0, 0)
            with kit.at(0.0, tall + 0.55, 0.08):
                b.wall_lamp(kit)
    for turn, y in ((0, 7.4), (0, 10.4), (0, 3.6), (62, 2.4), (-62, 2.4), (120, 6.6), (-120, 7.2), (55, 9.0),
                    (-55, 8.4), (180, 3.0), (180, 8.6)):
        with _on_wall(kit, turn, y):
            kit.use("plain", homes.WHITE)
            homes.casing(kit, -0.38, 0.0, 0.38, 1.0, -0.15, 0.1, 0.22)
            b.window(kit, 0.0, 0.0, 0.76, 1.0, z=0.035, up=2, paint=homes.WHITE, stone=False, plain=True)
            kit.use("concrete", b.STONE)
            kit.box((-0.52, -0.16, -0.05), (0.52, -0.07, 0.1), 0.0, 0)
    # Mill stones that are worn out lean at the foot.
    for x, roll in ((2.1, 12), (2.6, 16)):
        with kit.at(x, 0.62, FOOT + 0.05, tilt=78, turn=roll):
            kit.use("concrete", (0.75, 0.73, 0.68))
            kit.turned([(0.1, -0.09), (0.62, -0.09), (0.62, 0.09), (0.1, 0.09), (0.1, -0.09)], 20)
    _cap(kit)


def _cap(kit):
    """The boat shaped cap that is turned into the wind, and its fantail."""
    profile = [(1.0, 0.0), (0.98, 0.7), (0.86, 1.5), (0.62, 2.2), (0.3, 2.65), (0.0, 2.8)]
    boards = 24
    for k in range(boards):
        a, c = k * math.tau / boards, (k + 1) * math.tau / boards
        kit.use("plain", (0.92, 0.92, 0.92), "copy").shade(0.07)
        rows = [[(math.sin(t) * r * (NECK + 0.35), HIGH + y, math.cos(t) * r * (NECK + 0.8)) for t in (a, c)]
                for r, y in profile]
        kit.surface(rows)
    kit.use("plain", homes.WHITE)
    ring = [(math.sin(t) * (NECK + 0.4), HIGH + 0.05, math.cos(t) * (NECK + 0.85))
            for t in np.linspace(0, math.tau, 25)[:-1]]
    kit.tube(ring, 0.09, 6, closed=True)
    with kit.at(0.0, HIGH + 2.75, 0.0):
        kit.turned([(0.16, 0.0), (0.06, 0.12), (0.13, 0.28), (0.05, 0.42), (0.0, 0.75)], 9)
    hub, out = HUB
    kit.use("iron", (0.7, 0.7, 0.7))
    kit.tube([(0.0, hub, NECK - 0.6), (0.0, hub, out + 0.2)], 0.2, 10)
    # The fantail.
    z = -NECK - 2.3
    for s in (-1, 1):
        kit.use("plain", homes.WHITE)
        kit.beam((s * 0.9, HIGH + 0.3, -NECK - 0.3), (s * 0.18, HIGH + 2.7, z), 0.11, 0.13, 0.0)
        kit.beam((s * 0.5, HIGH + 1.9, -NECK + 0.4), (s * 0.18, HIGH + 2.7, z), 0.09, 0.11, 0.0)
    for k in range(6):
        with kit.at(0.0, HIGH + 2.7, z, tilt=k * 60):
            kit.use("plain", (1, 1, 1) if k % 2 else homes.WHITE, "copy" if k % 2 else "own")
            kit.beam((0.0, 0.1, 0.0), (0.0, 1.2, 0.0), 0.05, 0.05, 0.0)
            with kit.at(turn=28):
                kit.box((-0.015, 0.35, -0.24), (0.015, 1.2, 0.24), 0.0, 1)


def sails(kit):
    """The four sails around the origin, in the plane of x and y: a stock, a
    lattice of laths and cloth over part of it."""
    kit.density = 0.0
    kit.use("iron", (0.7, 0.7, 0.7))
    kit.box((-0.3, -0.3, -0.16), (0.3, 0.3, 0.2), 0.03)
    for k in range(4):
        with kit.at(roll=k * 90 + 20):
            kit.use("plain", homes.WHITE)
            kit.box((-0.14, 0.0, -0.1), (0.14, 1.6, 0.1), 0.0, 1)
            kit.box((-0.09, 1.5, -0.07), (0.09, REACH, 0.07), 0.0, 1)
            for x in (0.42, 0.95, 1.5):
                kit.box((x - 0.03, 1.5, -0.03), (x + 0.03, REACH, 0.0), 0.0, 1)
            kit.box((-0.4, 1.5, -0.03), (-0.34, REACH, 0.0), 0.0, 1)
            for i in range(15):
                y = 1.52 + i * (REACH - 1.56) / 14
                kit.box((-0.4, y - 0.022, 0.0), (1.52, y + 0.022, 0.035), 0.0, 0)
            # The cloth: a little belly, reefed at the tip.
            kit.use("canvas", (0.96, 0.93, 0.85))
            for flip in (False, True):
                rows = []
                for t in np.linspace(0, 1, 9):
                    y = 1.55 + (REACH * 0.8 - 1.55) * t
                    belly = [0.1 * math.sin(math.pi * (x - 0.1) / 1.4) * math.sin(math.pi * t)
                             for x in np.linspace(0.1, 1.5, 6)]
                    rows.append([(x, y, (0.05 if flip else 0.062) + out)
                                 for x, out in zip(np.linspace(0.1, 1.5, 6), belly)])
                kit.surface(rows, flip=flip)
