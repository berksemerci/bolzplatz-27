# SPDX-License-Identifier: GPL-2.0-or-later
"""What stands about in the works yard: the lorry, a fork lift truck, tipper
wagons, a crane on a pillar, the hut at the weighbridge, a bridge of pipes, a
tank on stilts, stacks of goods. Imported by works_together.py and
works_sets.py. Each stands on the ground around the origin of the kit."""
import math

import numpy as np

import buildings as b
import car
import cargo
from tall_kit import COPING, arched, bar, climb, hung_lamp, rail, round_
from works_inside import wheel_rim

RUST = (0.72, 0.44, 0.3)
GREY = (0.4, 0.44, 0.44)
MUSTARD = (0.84, 0.63, 0.24)
SLEEPER = (0.44, 0.35, 0.28)


# --- what drives --------------------------------------------------------------------------

def _wheel(kit, radius=0.44, wide=0.24, hub=(0.62, 0.24, 0.2), twin=False):
    """A lorry's wheel whose outer side looks along z."""
    kit.use("rubber")
    with kit.at(tilt=90):
        kit.turned([(radius * 0.6, -wide / 2), (radius - 0.03, -wide / 2), (radius, -wide / 2 + 0.05),
                    (radius, wide / 2 - 0.05), (radius - 0.03, wide / 2), (radius * 0.62, wide / 2)], 20)
        kit.use("plain", hub)
        deep = wide / 2 - (0.1 if twin else 0.03)
        kit.turned([(radius * 0.63, wide / 2 - 0.01), (radius * 0.58, deep), (radius * 0.3, deep + 0.02),
                    (radius * 0.24, deep + 0.07), (0.0, deep + 0.08)], 16)
        kit.use("iron", (0.8, 0.78, 0.75))
        for k in range(6):
            with kit.at(*round_(k * 60.0, radius * 0.42, deep + 0.01)):
                kit.box((-0.02, 0.0, -0.02), (0.02, 0.025, 0.02), 0.0)
        kit.use("plain", (0.05, 0.05, 0.055))
        kit.disc(radius * 0.6, -wide / 2 + 0.01, 14, down=True)


def lorry(kit, by="first", paint=(1, 1, 1)):
    """An old lorry with a flat bed between low boards, pointing to positive
    x, 6.7 m long."""
    kit.density = 0.0
    dark = (0.1, 0.1, 0.105)
    # Frame, wheels, tank.
    kit.use("steel", (0.24, 0.25, 0.26))
    for z in (-0.42, 0.42):
        kit.box((-3.2, 0.62, z - 0.05), (3.1, 0.82, z + 0.05), 0.0, 0)
    for x in (-2.9, -1.2, 0.4):
        kit.box((x - 0.05, 0.64, -0.42), (x + 0.05, 0.8, 0.42), 0.0, 2)
    for s in (-1, 1):
        with kit.at(2.3, 0.44, s * 0.9, turn=0 if s > 0 else 180):
            _wheel(kit)
        with kit.at(-1.9, 0.44, s * 0.88, turn=0 if s > 0 else 180):
            _wheel(kit, wide=0.42, twin=True)
        kit.use("plain", (0.58, 0.24, 0.2))
        with kit.at(-0.3, 0.62, s * 0.72, roll=90):
            kit.turned([(0.0, -0.45), (0.22, -0.45), (0.22, 0.45), (0.0, 0.45)], 12)
    kit.use("iron", (0.4, 0.38, 0.36))
    kit.tube([(-1.9, 0.44, -0.8), (-1.9, 0.44, 0.8)], 0.07, 6)
    kit.tube([(2.3, 0.44, -0.8), (2.3, 0.44, 0.8)], 0.06, 6)
    # The bed: boards, sides that fold down, a rack behind the cab.
    for i in range(10):
        kit.use("timber", (0.74, 0.62, 0.48)).shade(0.1)
        z = -1.1 + i * 0.22
        kit.box((-3.35, 0.94, z + 0.004), (1.05, 0.99, z + 0.216), 0.0, 0)
    kit.use("timber", (0.5, 0.42, 0.34))
    for x in np.linspace(-3.1, 0.8, 6):
        kit.box((x - 0.05, 0.82, -1.08), (x + 0.05, 0.94, 1.08), 0.0, 2)
    for s in (-1, 1):
        for k in range(2):
            kit.use("timber", paint, by).shade(0.04)
            kit.box((-3.35, 0.97 + k * 0.17, s * 1.12 - 0.015), (1.05, 1.13 + k * 0.17, s * 1.12 + 0.015), 0.0, 0)
        kit.use("iron", (0.35, 0.34, 0.33))
        for x in (-3.3, -1.85, -0.4, 1.0):
            kit.box((x - 0.025, 0.9, s * 1.14 - 0.02), (x + 0.025, 1.32, s * 1.14 + 0.02), 0.0, 1)
    for k in range(2):
        kit.use("timber", paint, by)
        kit.box((-3.37, 0.97 + k * 0.17, -1.12), (-3.34, 1.13 + k * 0.17, 1.12), 0.0, 2)
    kit.use("timber", (0.7, 0.58, 0.44))
    for k in range(5):
        kit.box((1.06, 1.0 + k * 0.24, -1.1), (1.1, 1.15 + k * 0.24, 1.1), 0.0, 2)
    for z in (-1.0, 0.0, 1.0):
        kit.box((1.1, 0.95, z - 0.04), (1.15, 2.16, z + 0.04), 0.0, 1)
    # The cab: a round shouldered box with a short nose.
    kit.use("plain", paint, by)
    half = 0.98
    body = [(1.24, half - 0.05, 0.78, 1.5, 2.3, 0.84, 0), (1.34, half, 0.74, 1.5, 2.42, 0.86, 0),
            (1.9, half, 0.74, 1.5, 2.46, 0.86, 0), (2.32, half, 0.74, 1.5, 2.38, 0.84, 0),
            (2.56, half - 0.02, 0.74, 1.44, 1.62, 0.84, 0), (2.9, half - 0.1, 0.74, 1.3, 1.46, 0.8, 0),
            (3.1, half - 0.24, 0.76, 1.16, 1.3, 0.76, 0)]
    car._skin(kit, body)
    car._quad(kit, (3.1, 0.76, 0.66), (3.1, 0.76, -0.66), (3.1, 1.3, -0.56), (3.1, 1.3, 0.56))
    car._quad(kit, (1.24, 0.78, -0.83), (1.24, 0.78, 0.83), (1.24, 2.28, 0.78), (1.24, 2.28, -0.78))
    kit.use("plain", (0.5, 0, 0), "glass")
    for s in (-1, 1):
        # Two panes in front with a post between, one at each side.
        pane = [(2.585, 1.64, s * 0.05), (2.585, 1.64, s * 0.8), (2.36, 2.26, s * 0.74), (2.36, 2.26, s * 0.05)]
        car._quad(kit, *(pane if s < 0 else pane[::-1]))
        side = [(1.52, 1.52, s * (half - 0.01)), (2.3, 1.52, s * (half - 0.01)), (2.22, 2.14, s * (half - 0.05)),
                (1.52, 2.16, s * (half - 0.05))]
        car._quad(kit, *(side if s > 0 else side[::-1]))
    kit.use("plain", dark)
    for s in (-1, 1):
        # Wings over the wheels, seams of the doors, steps.
        arc = [(2.3 + 0.6 * math.cos(a), 0.44 + 0.58 * math.sin(a)) for a in np.linspace(0.15, math.pi - 0.1, 9)]
        kit.surface([[(x, y, s * 0.72) for x, y in arc], [(x, y, s * 1.1) for x, y in arc]], flip=s > 0)
        kit.surface([[(x, y, s * 1.1) for x, y in arc], [(2.3 + (x - 2.3) * 0.86, 0.44 + (y - 0.44) * 0.86, s * 1.1)
                                                          for x, y in arc]], flip=s > 0)
        kit.box((1.28, 0.5, s * 0.96 - 0.12), (1.66, 0.55, s * 0.96 + 0.12), 0.0, 0)
        kit.box((1.4, 0.8, s * half), (1.415, 2.2, s * (half + 0.004)), 0.0)
        kit.box((1.44, 1.3, s * half), (1.6, 1.33, s * (half + 0.03)), 0.0)
        kit.tube([(2.45, 1.5, s * 0.96), (2.5, 1.75, s * 1.18)], 0.012, 4)
        kit.box((2.47, 1.66, s * 1.19 - 0.07), (2.5, 1.94, s * 1.19 + 0.07), 0.0)
    kit.box((3.1, 0.52, -1.02), (3.2, 0.7, 1.02), 0.02, 2)
    for k in range(7):
        kit.box((3.1, 0.82 + k * 0.065, -0.42), (3.125, 0.85 + k * 0.065, 0.42), 0.0, 2)
    kit.use("plain", (0.95, 0.94, 0.88))
    for s in (-1, 1):
        with kit.at(3.09, 1.0, s * 0.62, roll=-90):
            kit.turned([(0.12, -0.02), (0.13, 0.03), (0.09, 0.06), (0.0, 0.07)], 12)
    kit.use("plain", (0.6, 0.1, 0.08))
    for s in (-1, 1):
        kit.box((-3.4, 0.8, s * 0.85 - 0.09), (-3.37, 0.9, s * 0.85 + 0.09), 0.0)


def lorry_load(kit):
    """Boards and a few drums on the bed of the lorry."""
    with kit.at(-1.9, 1.0, 0.25):
        timber(kit, 2.6, 5, 4)
    for k, (x, z) in enumerate(((0.55, -0.7), (0.55, 0.0), (0.0, -0.72), (0.5, 0.7))):
        with kit.at(x, 0.99, z):
            cargo.drum(kit, [(0.52, 0.56, 0.54), (0.62, 0.34, 0.24)][k % 2])


def forklift(kit):
    """A fork lift truck of an older kind, its forks towards positive x."""
    kit.density = 0.0
    kit.use("steel", MUSTARD)
    kit.box((-0.75, 0.28, -0.5), (0.75, 0.62, 0.5), 0.05, 0)
    kit.box((-1.0, 0.3, -0.5), (-0.5, 1.02, 0.5), 0.1, 1)
    kit.box((0.5, 0.6, -0.48), (0.72, 1.06, 0.48), 0.05, 1)
    kit.use("steel", (0.28, 0.29, 0.3))
    for y in (0.55, 0.68, 0.81):
        kit.box((-1.02, y, -0.34), (-0.98, y + 0.05, 0.34), 0.0, 2)
    for x, r in ((0.5, 0.3), (-0.62, 0.24)):
        for s in (-1, 1):
            with kit.at(x, r, s * 0.5, turn=0 if s > 0 else 180):
                _wheel(kit, r, 0.2, (0.85, 0.82, 0.74))
    kit.use("rubber", (0.9, 0.8, 0.7))
    kit.box((-0.45, 0.62, -0.26), (0.05, 0.78, 0.26), 0.04)
    kit.box((-0.5, 0.76, -0.26), (-0.38, 1.16, 0.26), 0.04)
    kit.use("iron", (0.3, 0.3, 0.3))
    kit.tube([(0.5, 0.95, 0.0), (0.3, 1.14, 0.0)], 0.02, 5)
    with kit.at(0.3, 1.14, 0.0, roll=32):
        wheel_rim(kit, 0.17, 0.014, 3)
    # The guard over the driver.
    kit.use("steel", tuple(c * 0.94 for c in MUSTARD))
    for s in (-1, 1):
        bar(kit, (0.66, 1.0, s * 0.44), (0.46, 2.06, s * 0.44), 0.05)
        bar(kit, (-0.72, 0.98, s * 0.44), (-0.6, 2.06, s * 0.44), 0.05)
        bar(kit, (-0.62, 2.06, s * 0.44), (0.48, 2.06, s * 0.44), 0.05)
    for x in np.linspace(-0.62, 0.48, 7):
        bar(kit, (x, 2.06, -0.44), (x, 2.06, 0.44), 0.035)
    # Mast, chains and forks.
    kit.use("steel", (0.3, 0.32, 0.33))
    for s in (-1, 1):
        kit.box((0.86, 0.12, s * 0.33 - 0.05), (0.98, 2.35, s * 0.33 + 0.05), 0.0, 1)
        kit.box((0.9, 0.12, s * 0.22 - 0.03), (1.0, 2.3, s * 0.22 + 0.03), 0.0, 1)
    for y in (0.3, 1.3, 2.28):
        kit.box((0.86, y, -0.36), (0.94, y + 0.1, 0.36), 0.0, 2)
    kit.use("iron", (0.85, 0.83, 0.8))
    kit.tube([(0.92, 0.2, 0.0), (0.92, 1.95, 0.0)], 0.04, 8)
    kit.use("steel", (0.28, 0.29, 0.3))
    kit.box((1.0, 0.2, -0.45), (1.05, 0.72, 0.45), 0.0, 2)
    for s in (-1, 1):
        kit.box((1.05, 0.12, s * 0.28 - 0.06), (1.1, 0.7, s * 0.28 + 0.06), 0.0, 1)
        kit.solid([(1.05, 0.1, s * 0.28 - 0.06), (2.1, 0.1, s * 0.28 - 0.05), (2.1, 0.1, s * 0.28 + 0.05),
                   (1.05, 0.1, s * 0.28 + 0.06), (1.05, 0.16, s * 0.28 - 0.06), (2.1, 0.115, s * 0.28 - 0.05),
                   (2.1, 0.115, s * 0.28 + 0.05), (1.05, 0.16, s * 0.28 + 0.06)],
                  [(0, 1, 2, 3), (7, 6, 5, 4), (4, 5, 1, 0), (5, 6, 2, 1), (6, 7, 3, 2), (7, 4, 0, 3)], 0.0)
    kit.use("plain", (0.95, 0.94, 0.88))
    for s in (-1, 1):
        with kit.at(0.74, 0.96, s * 0.32, roll=-90):
            kit.turned([(0.07, 0.0), (0.06, 0.04), (0.0, 0.05)], 8)


def wagon(kit, load=None, gauge=0.66, tip=0.0, paint=(0.46, 0.5, 0.5)):
    """A tipper wagon for the narrow track, along x: a steel trough with a
    pointed bottom that tips over its rail. `load` is the paint and material
    of what is in it."""
    g = gauge / 2
    kit.use("steel", (0.3, 0.3, 0.3))
    for z in (-0.3, 0.3):
        kit.box((-0.86, 0.3, z - 0.035), (0.86, 0.42, z + 0.035), 0.0, 0)
    for x in (-0.84, 0.84):
        kit.box((x - 0.05, 0.28, -0.42), (x + 0.05, 0.44, 0.42), 0.0, 2)
        kit.box((x - 0.14 * (x < 0), 0.3, -0.12), (x + 0.14 * (x > 0), 0.42, 0.12), 0.0)
    for x in (-0.4, 0.4):
        for s in (-1, 1):
            with kit.at(x, 0.19, s * g, tilt=90 * s):
                kit.use("iron", (0.62, 0.58, 0.55))
                kit.turned([(0.1, -0.03), (0.2, -0.03), (0.2, -0.008), (0.16, 0.0), (0.155, 0.05), (0.1, 0.05),
                            (0.08, 0.03), (0.0, 0.03)], 14)
        kit.use("iron", (0.4, 0.38, 0.36))
        kit.tube([(x, 0.19, -g), (x, 0.19, g)], 0.03, 5)
    for x in (-0.7, 0.7):
        kit.use("steel", (0.34, 0.34, 0.34))
        bar(kit, (x, 0.42, -0.34), (x, 0.66, 0.0), 0.06)
        bar(kit, (x, 0.42, 0.34), (x, 0.66, 0.0), 0.06)
    with kit.at(0.0, 0.64, 0.0, tilt=tip):
        half, top = 0.7, 0.62
        prof = [(-0.56, top), (-0.5, 0.3), (-0.17, 0.02), (0.0, -0.03), (0.17, 0.02), (0.5, 0.3), (0.56, top)]
        kit.use("steel", paint)
        outer = [[(x, y, z) for z, y in prof] for x in (-half, half)]
        kit.surface(outer)
        kit.use("steel", tuple(c * 0.75 for c in paint))
        kit.surface([[(x, y, z * 0.97) for z, y in prof] for x in (-half, half)], flip=True)
        for s in (-1, 1):
            for out, flip in ((0.0, s < 0), (-0.02, s > 0)):
                kit.use("steel", paint)
                pts = [(s * (half + out), y, z) for z, y in prof]
                order = list(range(len(pts)))
                kit.add(pts, [order[::-1] if not flip else order], [(z, y) for z,
                                                                    y in (prof[::-1] if not flip else prof)])
            kit.use("steel", tuple(c * 0.85 for c in paint))
            kit.box((s * half - 0.03, 0.56, -0.58), (s * half + 0.03, 0.64, 0.58), 0.0, 2)
            bar(kit, (s * (half + 0.02), 0.02, 0.0), (s * (half + 0.02), 0.56, 0.0), 0.08, 0.05)
        for s in (-1, 1):
            kit.box((-half, 0.57, s * 0.56 - 0.03), (half, 0.63, s * 0.56 + 0.03), 0.0, 0)
        if load:
            layer, tone = load
            rise = lambda x, z: 0.5 + 0.26 * max(0.0, 1.0 - (x / 0.68) ** 2) * max(0.0, 1.0 - (z / 0.52) ** 2)
            kit.use(layer, tuple(c * 0.8 for c in tone))
            kit.surface([[(x, rise(x, z), z) for x in np.linspace(-0.68, 0.68,
                                                                  6)] for z in np.linspace(0.52, -0.52, 5)])
            for k in range(46):
                x, z = kit.between(-0.62, 0.62), kit.between(-0.46, 0.46)
                kit.use(layer, tone).shade(0.28)
                lump(kit, (x, rise(x, z) + 0.01, z), kit.between(0.06, 0.13))


def lump(kit, at, size):
    """A rough piece of coal, clay or stone: a block knocked out of shape. Its
    underside is left out, it always lies on others."""
    at = np.asarray(at, dtype=float)
    r = kit.rng
    a = r.uniform(0.0, 2 * math.pi)
    s, c = math.sin(a), math.cos(a)
    long, high = r.uniform(0.75, 1.2), r.uniform(0.5, 0.85)
    p = []
    for y, wide in ((-1, 1.0), (1, 0.66)):
        for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            x, z = x * wide * long * r.uniform(0.7, 1.1), z * wide * r.uniform(0.6, 1.0)
            p.append(at + size * np.array((x * c + z * s, y * high * r.uniform(0.7, 1.1), z * c - x * s)))
    kit.faceted(p, [(4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)])


def heap(kit, rx, rz, high, layer, tone, lumps=40, size=(0.07, 0.16), sides=22, rings=6):
    """Loose stuff tipped on the ground."""
    rows = []
    for i, t in enumerate(np.linspace(0.0, 1.0, rings)):
        row = []
        for k in range(sides):
            a = 2 * math.pi * k / sides
            wob = 1.0 + 0.1 * math.sin(3 * a + 1.3) + 0.06 * math.sin(7 * a + i)
            y = high * (1.0 - (1.0 - t) ** 1.25) * (1.0 + 0.08 * math.sin(5 * a + 2 * i) * (t > 0))
            row.append((math.sin(a) * rx * (1 - t * 0.97) * wob, y - 0.03, math.cos(a) * rz * (1 - t * 0.97) * wob))
        rows.append(row)
    kit.use(layer, tone)
    kit.surface(rows, closed_u=True)
    for _ in range(lumps):
        a, r = kit.between(0, 6.28), kit.between(0.1, 1.12) ** 0.7
        kit.use(layer, tone).shade(0.18)
        y = high * max(0.0, 1.0 - min(r, 1.0) ** 1.25) + 0.03
        lump(kit, (math.sin(a) * rx * r, y, math.cos(a) * rz * r), kit.between(*size))


# --- what stands for good -------------------------------------------------------------------

def pillar_crane(kit, by="second", turn=0.0, reach=4.6, high=5.6):
    """A crane on a pillar of iron, its jib along positive x."""
    kit.density = 0.0
    kit.use("concrete", (0.76, 0.74, 0.7))
    kit.box((-0.75, -0.05, -0.75), (0.75, 0.3, 0.75), 0.04)
    kit.use("iron", (0.6, 0.58, 0.55))
    for x in (-0.55, 0.55):
        for z in (-0.55, 0.55):
            with kit.at(x, 0.3, z):
                kit.turned([(0.05, 0.0), (0.05, 0.05), (0.02, 0.05), (0.02, 0.1), (0.0, 0.1)], 6)
    with kit.at(turn=turn):
        kit.use("steel", (1, 1, 1), by)
        kit.turned([(0.44, 0.3), (0.44, 0.38), (0.24, 0.5), (0.2, 1.4), (0.14, high - 0.4), (0.2, high - 0.36),
                    (0.2, high - 0.2), (0.0, high - 0.1)], 14)
        tip = np.array((reach, high - 0.15, 0.0))
        for z in (-0.16, 0.16):
            bar(kit, (0.15, 1.25, z), tip + (0, 0, z * 0.5), 0.08, 0.16)
            bar(kit, (0.0, high - 0.3, z), tip + (0, 0.05, z * 0.5), 0.05, 0.08)
        for t in np.linspace(0.12, 0.92, 7):
            at = np.array((0.15, 1.25, 0.0)) * (1 - t) + tip * t
            kit.box(at - (0.04, 0.05, 0.16 - 0.08 * t), at + (0.04, 0.05, 0.16 - 0.08 * t), 0.0, 2)
        for t in (0.3, 0.55, 0.78):
            a = np.array((0.15, 1.25, 0.0)) * (1 - t) + tip * t
            c = np.array((0.0, high - 0.3, 0.0)) * (1 - t) + tip * t
            bar(kit, a, c, 0.06)
        kit.use("iron", (0.55, 0.53, 0.5))
        with kit.at(*tip, tilt=90):
            kit.turned([(0.0, -0.05), (0.22, -0.05), (0.18, 0.0), (0.22, 0.05), (0.0, 0.05)], 14)
        kit.tube([tuple(tip + (0.2, 0.0, 0.0)), (reach + 0.2, 2.75, 0.0)], 0.016, 4)
        kit.tube([tuple(tip + (0.0, 0.2, 0.0)), (0.12, high, 0.0), (-0.45, 1.5, 0.0)], 0.014, 4)
        with kit.at(reach + 0.2, 2.6, 0.0):
            kit.use("steel", MUSTARD)
            kit.box((-0.14, -0.15, -0.09), (0.14, 0.2, 0.09), 0.03)
            kit.use("iron", (0.6, 0.58, 0.56))
            kit.tube([(0, -0.15, 0), (0, -0.28, 0), (0.1, -0.38, 0), (0.06, -0.5, 0), (-0.08, -0.46, 0)], 0.03, 5)
        # The winch with its crank wheels.
        kit.use("iron", (0.62, 0.6, 0.57))
        with kit.at(-0.42, 1.35, 0.0, tilt=90):
            kit.turned([(0.0, -0.3), (0.14, -0.3), (0.12, -0.26), (0.12, 0.26), (0.14, 0.3), (0.0, 0.3)], 10)
            with kit.at(0.0, 0.36, 0.0):
                wheel_rim(kit, 0.34, 0.022, 5)
        kit.use("steel", (1, 1, 1), by)
        for z in (-0.33, 0.33):
            bar(kit, (-0.1, 1.0, z), (-0.5, 1.45, z), 0.05, 0.12)


def hut(walls, kit, wide=3.0, deep=2.5):
    """The hut at the weighbridge: brick, a bay of windows, a slate roof with
    a stove pipe, a clock without numbers."""
    half, eave = wide / 2, 2.55
    front = [(-half + 0.35, 0.95, half - 0.35, 2.15)]
    right = [(-0.95, 0.0, -0.1, 2.15, 0.0), (0.3, 0.95, 0.95, 2.05)]
    walls.density, kit.density = 9.0, 0.0
    tint = b.BRICK[0]
    arched(walls, -half, half, 0.0, eave, front, paint=tint, deep=0.16)
    with walls.at(half, 0.0, -deep / 2, turn=90):
        arched(walls, -deep / 2, deep / 2, 0.0, eave, [h[:4] for h in right], paint=tint, deep=0.16)
    with walls.at(-half, 0.0, -deep / 2, turn=-90):
        b.wall(walls, -deep / 2, deep / 2, 0.0, eave, paint=tint)
    with walls.at(0.0, 0.0, -deep, turn=180):
        b.wall(walls, -half, half, 0.0, eave, paint=tint)
    b.window(kit, 0.0, 0.95, wide - 0.7, 1.2, across=5, up=2, paint=(1, 1, 1), by="accent", thin=0.05)
    with kit.at(half, 0.0, -deep / 2, turn=90):
        b.window(kit, 0.625, 0.95, 0.65, 1.1, across=2, up=2, paint=(1, 1, 1), by="accent")
        kit.use("timber", (1, 1, 1), "accent")
        kit.box((-0.93, 0.05, -0.12), (-0.12, 2.1, -0.07), 0.0, 1)
        kit.use("timber", (0.84, 0.84, 0.84), "accent")
        for y in (0.3, 1.0, 1.75):
            kit.box((-0.88, y, -0.07), (-0.17, y + 0.1, -0.05), 0.0, 0)
        kit.use("concrete", b.STONE)
        kit.box((-1.05, 0.0, -0.02), (0.0, 0.12, 0.35), 0.012, 0)
        with kit.at(-0.52, 2.2, 0.03):
            hung_lamp(kit, 0.42, 0.8)
    # A roof with four slopes.
    over, rise = 0.28, 1.0
    a, d = half + over, deep / 2 + over
    ridge = half - deep / 2 + 0.1
    kit.use("slates", b.SLATE)
    with kit.at(0.0, eave, -deep / 2):
        e = [(-a, 0, d), (a, 0, d), (a, 0, -d), (-a, 0, -d)]
        r = [(-ridge, rise, 0), (ridge, rise, 0)]
        with kit.light(6.0):
            kit.surface([[e[0], e[1]], [r[0], r[1]]])
            kit.surface([[e[2], e[3]], [r[1], r[0]]])
            kit.surface([[e[1], e[2]], [r[1], r[1]]])
            kit.surface([[e[3], e[0]], [r[0], r[0]]])
        kit.use("timber", (0.86, 0.84, 0.78))
        for p, q in ((0, 1), (1, 2), (2, 3), (3, 0)):
            bar(kit, np.array(e[p]) + (0, -0.05, 0), np.array(e[q]) + (0, -0.05, 0), 0.04, 0.14)
        kit.use("timber", (0.5, 0.46, 0.4))
        kit.surface([[(-a, -0.01, -d), (a, -0.01, -d)], [(-a, -0.01, d), (a, -0.01, d)]])
        kit.use("slates", tuple(c * 0.85 for c in b.SLATE))
        kit.tube([r[0], r[1]], 0.07, 5)
        for p, q in ((e[0], r[0]), (e[1], r[1]), (e[2], r[1]), (e[3], r[0])):
            kit.tube([p, q], 0.05, 5)
        kit.use("iron", (0.4, 0.4, 0.4))
        with kit.at(-half + 0.5, 0.3, -0.5):
            kit.turned([(0.08, 0.0), (0.08, 1.3), (0.0, 1.3)], 8)
            kit.turned([(0.15, 1.38), (0.03, 1.5), (0.0, 1.5)], 8)


def weigh_plate(kit, long=7.0, wide=2.7):
    """The plate of the weighbridge, set into the ground."""
    kit.use("iron", (0.58, 0.56, 0.54))
    kit.box((-long / 2, -0.1, -wide / 2), (long / 2, 0.012, wide / 2), 0.0, 0)
    kit.use("iron", (0.82, 0.78, 0.74))
    for i in range(4):
        x = -long / 2 + 0.1 + i * (long - 0.1) / 4
        for z in (-wide / 2 + 0.1, 0.02):
            kit.box((x, 0.0, z), (x + (long - 0.1) / 4 - 0.1, 0.022, z + wide / 2 - 0.12), 0.0, 0)


def gate_pier(walls, kit, high=3.3, lamp=True):
    """A pillar of brick with a cap of stone, a ball or a lantern on it."""
    walls.density, kit.density = 8.0, 0.0
    walls.use("brick", b.BRICK[0])
    for turn in range(4):
        with walls.at(turn=turn * 90):
            b.wall(walls, -0.42, 0.42, 0.0, high, z=0.42, paint=b.BRICK[0])
    with walls.light(0.0):
        walls.use("brick", (0.52, 0.31, 0.25))
        walls.box((-0.5, 0.0, -0.5), (0.5, 0.6, 0.5), 0.0, 0)
        walls.use("brick", b.BRICK[0])
        walls.box((-0.49, high - 0.34, -0.49), (0.49, high - 0.18, 0.49), 0.0, 0)
    kit.use("concrete", COPING)
    kit.box((-0.58, high, -0.58), (0.58, high + 0.16, 0.58), 0.03)
    kit.solid([(-0.5, high + 0.16, 0.5), (0.5, high + 0.16, 0.5), (0.5, high + 0.16, -0.5), (-0.5, high + 0.16, -0.5),
               (-0.16, high + 0.36, 0.16), (0.16, high + 0.36, 0.16), (0.16, high + 0.36, -0.16),
               (-0.16, high + 0.36, -0.16)],
              [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 0.0)
    if lamp:
        y = high + 0.36
        kit.use("iron", (0.35, 0.4, 0.38))
        kit.turned([(0.1, y), (0.05, y + 0.08), (0.04, y + 0.25), (0.13, y + 0.32)], 8)
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        kit.turned([(0.12, y + 0.32), (0.19, y + 0.5), (0.17, y + 0.68)], 8)
        kit.use("iron", (0.35, 0.4, 0.38))
        kit.turned([(0.24, y + 0.68), (0.1, y + 0.82), (0.03, y + 0.92), (0.0, y + 0.94)], 8)


def iron_gate(kit, wide, high=2.3, by="accent"):
    """One leaf of a gate of iron bars, hung at the origin, along x."""
    kit.use("steel", (1, 1, 1), by)
    kit.box((0.0, 0.12, -0.035), (0.08, high + 0.1, 0.035), 0.0, 1)
    kit.box((wide - 0.08, 0.12, -0.035), (wide, high - 0.3, 0.035), 0.0, 1)
    for y in (0.14, 0.95):
        kit.box((0.0, y, -0.025), (wide, y + 0.07, 0.025), 0.0, 0)
    top = lambda x: high - 0.3 * (x / wide) ** 1.6
    path = [(x, top(x), 0.0) for x in np.linspace(0.04, wide - 0.04, 7)]
    kit.tube(path, 0.03, 5)
    count = round(wide / 0.15)
    for i in range(1, count):
        x = wide * i / count
        bar(kit, (x, 0.15, 0.0), (x, top(x) + 0.16, 0.0), 0.022)
    bar(kit, (0.05, 0.2, 0.02), (wide - 0.05, 0.96, 0.02), 0.03, 0.05)


def low_wall(walls, kit, x0, x1, high=1.0, gap=3.2, dense=5.0, tint=b.BRICK[0]):
    """A wall of brick along x with pillars and a coping, both sides to be
    seen."""
    with walls.light(dense):
        for turn, a, c in ((0, x0, x1), (180, -x1, -x0)):
            with walls.at(turn=turn):
                b.wall(walls, a, c, 0.0, high, z=0.12, paint=tint)
    with walls.light(0.0), kit.light(0.0):
        count = max(1, round((x1 - x0) / gap))
        walls.use("brick", tint)
        for i in range(count + 1):
            x = x0 + (x1 - x0) * i / count
            # One in front of the wall and one behind it: light is measured in
            # the middle of a side, which for a whole one lies in the wall.
            for z0, z1 in ((-0.2, -0.11), (0.11, 0.2)):
                walls.box((x - 0.22, 0.0, z0), (x + 0.22, high + 0.02, z1), 0.0, 1)
        kit.use("concrete", COPING)
        for i in range(count):
            a, c = (x0 + (x1 - x0) * k / count for k in (i, i + 1))
            kit.box((a + 0.005, high, -0.2), (c - 0.005, high + 0.1, 0.2), 0.012, 0)


PIPES = [(0.24, (0.82, 0.82, 0.78), "own"), (0.17, (1, 1, 1), "accent"), (0.12, (0.66, 0.42, 0.3), "own")]


def pipe_bridge(kit, x0, x1, y=5.1, posts=(), deep=1.5, down=0.0):
    """Three pipes on a girder across the yard, from x0 to x1, its posts at
    `posts`."""
    kit.density = 0.0
    kit.use("steel", GREY)
    half = deep / 2
    for z in (-half, half):
        for dy in (0.0, -0.75):
            bar(kit, (x0, y + dy, z), (x1, y + dy, z), 0.09, 0.14)
        count = max(2, round((x1 - x0) / 1.5))
        for i in range(count):
            a, c = (x0 + (x1 - x0) * k / count for k in (i, i + 1))
            bar(kit, (a, y - 0.75, z), (c, y, z) if i % 2 == 0 else (c, y - 0.75, z), 0.06) if i % 2 == 0 \
                else bar(kit, (a, y, z), (c, y - 0.75, z), 0.06)
            bar(kit, (c, y - 0.75, z), (c, y, z), 0.05)
    for i in range(round((x1 - x0) / 1.5) + 1):
        x = x0 + (x1 - x0) * i / round((x1 - x0) / 1.5)
        bar(kit, (x, y + 0.04, -half), (x, y + 0.04, half), 0.1, 0.1)
    for x in posts:
        for z in (-half, half):
            bar(kit, (x - 0.5, 0.0, z * 1.25), (x - 0.12, y - 0.75, z), 0.12)
            bar(kit, (x + 0.5, 0.0, z * 1.25), (x + 0.12, y - 0.75, z), 0.12)
            bar(kit, (x - 0.34, 1.6, z * 1.18), (x + 0.34, 1.6, z * 1.18), 0.07)
            bar(kit, (x - 0.24, 3.0, z * 1.1), (x + 0.24, 3.0, z * 1.1), 0.07)
        kit.use("concrete", (0.75, 0.73, 0.69))
        for dx in (-0.5, 0.5):
            for z in (-half * 1.25, half * 1.25):
                kit.box((x + dx - 0.22, -0.05, z - 0.22), (x + dx + 0.22, 0.16, z + 0.22), 0.0)
        kit.use("steel", GREY)
    z = half - 0.3
    for radius, paint, by in PIPES:
        high = y + 0.1 + radius
        path = [(x0 - 0.3, high, z), (x1 + 0.3, high, z)]
        if down:
            # Both ends come out of the ground.
            path = [(x0 + down, 0.0, z), (x0 + down, high, z), (x1 - down, high, z), (x1 - down, 0.0, z)]
        pipe(kit, path, radius, paint, by, 3.0)
        z -= 0.48


def pipe(kit, path, radius, paint=(0.8, 0.8, 0.76), by="own", gap=2.5, sides=12, layer="steel"):
    """A pipe along straight pieces, with a flange where two meet."""
    kit.use(layer, paint, by)
    path = [np.asarray(q, dtype=float) for q in path]
    round_path = [path[0]]
    for i in range(1, len(path) - 1):
        a, m, c = path[i - 1], path[i], path[i + 1]
        r = min(radius * 1.8, np.linalg.norm(a - m) * 0.45, np.linalg.norm(c - m) * 0.45)
        p, q = m + (a - m) / np.linalg.norm(a - m) * r, m + (c - m) / np.linalg.norm(c - m) * r
        for t in np.linspace(0, 1, 5):
            round_path.append((1 - t) ** 2 * p + 2 * t * (1 - t) * m + t * t * q)
    round_path.append(path[-1])
    kit.tube(round_path, radius, sides)
    for a, c in zip(path, path[1:]):
        long = float(np.linalg.norm(c - a))
        kit.use(layer, tuple(c * 0.84 for c in paint), by)
        for k in range(1, max(1, int(long / gap)) + 1):
            at = a + (c - a) * (k - 0.5) / max(1, int(long / gap))
            way = (c - a) / long
            kit.tube([at - way * 0.05, at + way * 0.05], radius * 1.3, sides)


def tank(kit, high=4.6, radius=1.75, tall=2.3):
    """A water tank on stilts."""
    kit.density = 0.0
    kit.use("steel", GREY)
    legs = [round_(45 + 90 * k, radius * 1.12, 0.0) for k in range(4)]
    tops = [round_(45 + 90 * k, radius * 0.8, high) for k in range(4)]
    for foot_, top in zip(legs, tops):
        bar(kit, foot_, top, 0.16)
    for k in range(4):
        a, c = k, (k + 1) % 4
        for t0, t1 in ((0.04, 0.5), (0.5, 0.96)):
            p = lambda q, t: legs[q] * (1 - t) + tops[q] * t
            bar(kit, p(a, t0), p(c, t1), 0.05)
            bar(kit, p(c, t0), p(a, t1), 0.05)
            bar(kit, p(a, t1), p(c, t1), 0.1)
    kit.use("concrete", (0.75, 0.73, 0.69))
    for foot_ in legs:
        kit.box(foot_ - (0.28, 0.05, 0.28), foot_ + (0.28, 0.18, 0.28), 0.0)
    kit.use("timber", (0.5, 0.42, 0.34))
    for k in np.linspace(-radius * 0.85, radius * 0.85, 7):
        kit.box((-radius * 1.05, high, k - 0.08), (radius * 1.05, high + 0.14, k + 0.08), 0.0, 0)
    y = high + 0.14
    kit.use("steel", (0.64, 0.63, 0.57))
    kit.turned([(radius, y), (radius, y + tall), (radius + 0.06, y + tall), (radius + 0.06, y + tall + 0.06),
                (radius * 0.55, y + tall + 0.5), (0.1, y + tall + 0.78), (0.0, y + tall + 0.8)], 24)
    kit.disc(radius, y, 24, down=True)
    kit.use("steel", (0.55, 0.54, 0.49))
    for t in (0.03, 0.34, 0.66):
        kit.turned([(radius + 0.03, y + tall * t), (radius + 0.03, y + tall * t + 0.07)], 24)
    for k in range(12):
        with kit.at(turn=k * 30 + 15):
            kit.box((-0.03, y, radius - 0.01), (0.03, y + tall, radius + 0.02), 0.0, 1)
    kit.use("steel", (0.55, 0.58, 0.58))
    with kit.at(turn=-20):
        climb(kit, (0.0, 0.2, radius + 0.32), (0.0, y + tall + 0.2, radius + 0.32))
    pipe(kit, [(0.3, y, 0.0), (0.3, 0.9, 0.0), (0.3, 0.9, radius + 0.6), (0.3, 0.0, radius + 0.6)], 0.08,
         (0.5, 0.52, 0.52), gap=1.6, sides=8)


def yard_lamp(kit, high=5.0):
    """A lamp on a wooden mast with a wide shade, over positive z."""
    kit.density = 0.0
    kit.use("steel", (0.42, 0.47, 0.45))
    kit.turned([(0.19, -0.05), (0.19, 0.08), (0.14, 0.12), (0.13, 1.1), (0.15, 1.14), (0.15, 1.2), (0.085, 1.28),
                (0.07, high + 0.2), (0.1, high + 0.24), (0.0, high + 0.34)], 10)
    kit.tube([(0, high - 0.5, 0.05), (0, high - 0.05, 0.35), (0, high + 0.05, 0.8), (0, high - 0.05, 1.05)], 0.024, 5)
    kit.tube([(0, high - 0.1, 0.08), (0, high - 0.05, 0.8)], 0.014, 4)
    with kit.at(0.0, high - 0.12, 1.05):
        kit.use("plain", (0.24, 0.36, 0.33))
        kit.turned([(0.36, -0.08), (0.34, -0.04), (0.13, 0.06), (0.05, 0.13), (0.0, 0.14)], 14)
        kit.use("plain", (0.9, 0.9, 0.86))
        kit.turned([(0.0, 0.03), (0.13, 0.03), (0.36, -0.08)][::-1], 14)
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        kit.turned([(0.0, -0.17), (0.07, -0.12), (0.08, -0.03), (0.0, 0.03)], 8)


# --- stacks -----------------------------------------------------------------------------

def timber(kit, long=3.6, across=6, layers=5, wide=0.19, thick=0.07, tone=(0.8, 0.79, 0.76)):
    """Boards in a stack with laths between, along x."""
    y = 0.1
    kit.use("timber", SLEEPER)
    for x in (-long * 0.36, long * 0.36):
        kit.box((x - 0.06, 0.0, -across * wide / 2), (x + 0.06, 0.1, across * wide / 2), 0.0, 2)
    for j in range(layers):
        for i in range(across):
            z = (i - (across - 1) / 2) * (wide + 0.012)
            move = kit.between(-0.06, 0.06)
            kit.use("timber", tone).shade(0.13)
            kit.box((-long / 2 + move, y, z - wide / 2), (long / 2 + move, y + thick, z + wide / 2), 0.0, 0)
        y += thick
        if j < layers - 1:
            kit.use("timber", (0.7, 0.58, 0.44))
            for x in (-long * 0.38, 0.0, long * 0.38):
                kit.box((x - 0.02, y, -across * wide / 2), (x + 0.02, y + 0.022, across * wide / 2), 0.0, 2)
            y += 0.022


def bottles(kit, across=5, deep=3):
    """Gas bottles in a cage of steel, painted like the copy."""
    w, d = across * 0.25 + 0.14, deep * 0.25 + 0.14
    kit.use("steel", (0.46, 0.5, 0.5))
    kit.box((-w / 2, 0.06, -d / 2), (w / 2, 0.12, d / 2), 0.0, 0)
    for x in (-w / 2, 0.0, w / 2):
        for z in (-d / 2, d / 2):
            bar(kit, (x, 0.0, z), (x, 1.5, z), 0.045)
    for y in (0.5, 1.0, 1.48):
        for z in (-d / 2, d / 2):
            bar(kit, (-w / 2, y, z), (w / 2, y, z), 0.035)
        for x in (-w / 2, w / 2):
            bar(kit, (x, y, -d / 2), (x, y, d / 2), 0.035)
    for i in range(across):
        for j in range(deep):
            x, z = (i - (across - 1) / 2) * 0.25, (j - (deep - 1) / 2) * 0.25
            tall = 1.24 + 0.08 * ((i * 7 + j * 3) % 3)
            with kit.at(x, 0.12, z):
                kit.use("plain", (1, 1, 1), "copy") if (i + j) % 4 else kit.use("plain", (0.5, 0.53, 0.52))
                kit.turned([(0.1, 0.0), (0.11, 0.03), (0.11, tall - 0.22)], 9)
                kit.use("plain", (0.9, 0.88, 0.82) if (i * 3 + j) % 3 else (0.3, 0.32, 0.32))
                kit.turned([(0.11, tall - 0.22), (0.085, tall - 0.1), (0.04, tall - 0.04), (0.04, tall), (0.0, tall)],
                           9)
                kit.use("iron", (1.0, 0.85, 0.5))
                kit.box((-0.02, tall, -0.02), (0.02, tall + 0.09, 0.02), 0.0)


def drums(kit):
    """Drums on two pallets, most in the paint of the copy."""
    for x in (-0.65, 0.65):
        with kit.at(x, 0.0, 0.0):
            cargo.pallet(kit, 0.9)
            for i, (dx, dz) in enumerate(((-0.3, -0.24), (0.3, -0.22), (-0.28, 0.32), (0.31, 0.33))):
                with kit.at(dx, 0.124, dz, turn=i * 70 + x * 90):
                    cargo.drum(kit, (1, 1, 1), "copy") if (i + (x > 0)) % 4 else cargo.drum(kit, (0.5, 0.52, 0.5))
    # One lies next to them, held by a wedge.
    with kit.at(1.75, 0.3, 0.05, tilt=90):
        cargo.drum(kit, (0.86, 0.86, 0.84), "copy")
    kit.use("timber", SLEEPER)
    for s in (-1, 1):
        kit.box((1.75 + s * 0.3 - 0.07, 0.0, -0.1), (1.75 + s * 0.3 + 0.07, 0.1, 0.6), 0.0, 2)


def coils(kit, paint=(0.7, 0.7, 0.68)):
    """Coils of wire leaning on each other on a beam."""
    kit.use("timber", SLEEPER)
    for z in (-0.28, 0.28):
        kit.box((-1.3, 0.0, z - 0.06), (1.3, 0.1, z + 0.06), 0.0, 0)
    for i in range(4):
        x = -0.95 + i * 0.56
        with kit.at(x, 0.1 + 0.52, 0.0, roll=82, turn=kit.between(-4, 4)):
            for k, (r, y) in enumerate(((0.52, -0.14), (0.5, -0.05), (0.53, 0.05), (0.5, 0.14), (0.42, 0.0))):
                kit.use("iron", [paint, RUST][i % 2]).shade(0.08)
                ring = [(math.sin(a) * r, y, math.cos(a) * r) for a in np.linspace(0, 2 * math.pi, 19)[:-1]]
                kit.tube(ring, 0.055, 5, closed=True)
            kit.use("steel", (0.3, 0.3, 0.3))
            for a in (0.4, 2.5, 4.6):
                kit.box((math.sin(a) * 0.48 - 0.07, -0.2, math.cos(a) * 0.48 - 0.07),
                        (math.sin(a) * 0.48 + 0.07, 0.2, math.cos(a) * 0.48 + 0.07), 0.0)


def girders(kit, long=4.6):
    """Steel girders on sleepers, along x."""
    kit.use("timber", SLEEPER)
    for x in (-long * 0.34, long * 0.34):
        kit.box((x - 0.1, 0.0, -0.75), (x + 0.1, 0.14, 0.75), 0.0, 2)

    def beam(z, y, move, tone):
        kit.use("steel", tone).shade(0.06)
        for dy in (0.0, 0.2):
            kit.box((-long / 2 + move, y + dy, z - 0.09), (long / 2 + move, y + dy + 0.022, z + 0.09), 0.0, 0)
        kit.box((-long / 2 + move, y, z - 0.012), (long / 2 + move, y + 0.22, z + 0.012), 0.0, 0)

    for i in range(6):
        beam(-0.6 + i * 0.24, 0.14, kit.between(-0.15, 0.15), (0.62, 0.36, 0.26))
    for i in range(4):
        beam(-0.42 + i * 0.25, 0.37, kit.between(-0.15, 0.15), (0.58, 0.34, 0.26))
