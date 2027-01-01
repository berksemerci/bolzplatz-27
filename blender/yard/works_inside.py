# SPDX-License-Identifier: GPL-2.0-or-later
"""What one sees through the open doors: a fitting shop with its benches, a
lathe, a drill, a hoist and a shaft that drives them, and the shelves of the
store. Imported by works_halls.py."""
import math

import numpy as np

import buildings as b
import cargo
from tall_kit import bar

MACHINE = (0.52, 0.64, 0.58)
BRIGHT = (0.95, 0.95, 0.94)
CAST = (0.5, 0.5, 0.49)


def _faces(kit, half, high, deep):
    """Floor, whitewashed walls with a painted foot, and the boards above."""
    white, foot = (0.97, 0.95, 0.89), (0.6, 0.7, 0.64)
    with kit.light(3.0):
        for low, top, paint in ((0.0, 1.35, foot), (1.35, high, white)):
            kit.use("plaster", paint)
            kit.surface([[(-half, low, -0.2), (-half, low, -deep)][::-1],
                         [(-half, top, -0.2), (-half, top, -deep)][::-1]],
                        flip=True)
            kit.surface([[(half, low, -0.2), (half, low, -deep)], [(half, top, -0.2), (half, top, -deep)]], flip=True)
            kit.surface([[(-half, low, -deep), (half, low, -deep)], [(-half, top, -deep), (half, top, -deep)]])
        kit.use("plaster", white)
        # Inside of the front wall, left and right of the door.
        for x0, x1 in ((-half, -2.0), (2.0, half)):
            kit.surface([[(x1, 0.0, -0.22), (x0, 0.0, -0.22)], [(x1, high, -0.22), (x0, high, -0.22)]])
        kit.use("concrete", (0.84, 0.82, 0.78))
        kit.surface([[(-half, -0.01, -0.1), (half, -0.01, -0.1)], [(-half, -0.01, -deep), (half, -0.01, -deep)]])
        # The pointed part at the back; above is the roof with its windows.
        rise = 3.0
        kit.add([(-half, high, -deep), (half, high, -deep), (0.0, high + rise, -deep)], [[0, 1, 2]],
                [(-half, high), (half, high), (0.0, high + rise)], [(0.0, 0.0), (2 * half, 0.0), (half, rise)], [0],
                [(2 * half, rise)])


def vice(kit):
    kit.use("iron", (0.5, 0.56, 0.6))
    kit.box((-0.07, 0.0, -0.16), (0.07, 0.13, 0.08), 0.0)
    kit.box((-0.09, 0.1, 0.02), (0.09, 0.2, 0.07), 0.0)
    kit.box((-0.09, 0.05, 0.1), (0.09, 0.2, 0.17), 0.0)
    kit.use("iron", BRIGHT)
    kit.tube([(0.0, 0.08, 0.1), (0.0, 0.08, 0.36)], 0.018, 5)
    kit.tube([(-0.12, 0.08, 0.34), (0.12, 0.08, 0.34)], 0.01, 4)


def workbench(kit, long=3.4):
    """A bench along a wall behind it, which somebody at it looks at."""
    kit.use("timber", (0.78, 0.64, 0.46))
    kit.box((-long / 2, 0.78, -0.72), (long / 2, 0.87, 0.0), 0.012, 0)
    kit.use("timber", (0.6, 0.5, 0.38))
    for x in np.linspace(-long / 2 + 0.1, long / 2 - 0.1, 4):
        kit.box((x - 0.05, 0.0, -0.66), (x + 0.05, 0.78, -0.56), 0.0, 1)
        kit.box((x - 0.05, 0.0, -0.14), (x + 0.05, 0.78, -0.04), 0.0, 1)
    kit.box((-long / 2, 0.24, -0.66), (long / 2, 0.28, -0.06), 0.0, 0)
    for i in range(3):
        x = -long / 2 + 0.55 + i * 0.55
        kit.use("timber", (0.44, 0.5, 0.46))
        kit.box((x - 0.24, 0.56, -0.1), (x + 0.24, 0.76, 0.015), 0.0, 0)
        kit.use("iron", BRIGHT)
        kit.box((x - 0.05, 0.64, 0.015), (x + 0.05, 0.67, 0.04), 0.0)
    for x in (-long * 0.22, long * 0.3):
        with kit.at(x, 0.87, -0.1):
            vice(kit)
    # A board of tools behind it.
    kit.use("timber", (0.66, 0.56, 0.42))
    kit.box((-long / 2 + 0.1, 1.2, -0.75), (long / 2 - 0.1, 2.05, -0.72), 0.0, 0)
    for i in range(15):
        x = -long / 2 + 0.28 + i * (long - 0.56) / 14
        kit.use("iron", BRIGHT if i % 3 else (0.5, 0.48, 0.46))
        tall = 0.22 + 0.3 * abs(math.sin(i * 1.7))
        kit.box((x - 0.018, 1.95 - tall, -0.72), (x + 0.018, 1.95, -0.7), 0.0, 1)
        if i % 2:
            kit.box((x - 0.06, 1.88, -0.72), (x + 0.06, 1.95, -0.69), 0.0, 0)
        else:
            kit.use("timber", (0.72, 0.5, 0.3))
            kit.box((x - 0.022, 1.95 - tall, -0.72), (x + 0.022, 2.06 - tall, -0.69), 0.0, 1)
    for x, w in ((-long * 0.4, 0.4), (long * 0.05, 0.3)):
        kit.use("steel", (0.58, 0.32, 0.24))
        kit.box((x - w / 2, 0.87, -0.5), (x + w / 2, 1.05, -0.28), 0.0, 0)


def lathe(kit, long=2.6):
    kit.use("steel", MACHINE)
    for x in (-long / 2 + 0.28, long / 2 - 0.25):
        kit.box((x - 0.24, 0.0, -0.3), (x + 0.24, 0.7, 0.3), 0.03, 1)
    kit.box((-long / 2, 0.68, -0.27), (long / 2, 0.86, 0.27), 0.02, 0)
    kit.box((-long / 2, 0.86, -0.3), (-long / 2 + 0.72, 1.42, 0.3), 0.05, 1)
    kit.box((long / 2 - 0.42, 0.9, -0.18), (long / 2 - 0.1, 1.24, 0.18), 0.03, 1)
    kit.use("iron", BRIGHT)
    for z in (-0.15, 0.15):
        kit.box((-long / 2 + 0.72, 0.86, z - 0.04), (long / 2 - 0.02, 0.91, z + 0.04), 0.0, 0)
    y = 1.17
    with kit.at(-long / 2 + 0.72, y, 0.0, roll=-90):
        kit.turned([(0.24, 0.0), (0.24, 0.14), (0.1, 0.14)], 16)
        kit.turned([(0.1, 0.1), (0.1, long * 0.5), (0.0, long * 0.5)], 12)
    kit.use("steel", tuple(c * 0.86 for c in MACHINE))
    kit.box((-0.12, 0.9, -0.3), (0.28, 1.0, 0.36), 0.015, 2)
    kit.use("iron", (0.7, 0.68, 0.66))
    kit.box((0.02, 1.0, 0.02), (0.16, 1.18, 0.2), 0.0)
    for x, yy, r in ((0.08, 0.78, 0.12), (long / 2 - 0.02, 1.08, 0.09)):
        if r > 0.1:
            with kit.at(x, yy, 0.36, tilt=90):
                wheel_rim(kit, r)
        else:
            with kit.at(x, yy, 0.0, roll=-90):
                wheel_rim(kit, r)
    # The belt up to the shaft.
    kit.use("rubber", (0.9, 0.7, 0.5))
    for z in (-0.16, 0.16):
        bar(kit, (-long / 2 + 0.3, 1.36, z), (-long / 2 + 0.3, 3.9, z * 0.9), 0.11, 0.02, up=(0, 0, 1))


def wheel_rim(kit, radius, thick=0.016, spokes=4):
    """A hand wheel that lies flat around the origin."""
    ring = [(math.sin(a) * radius, 0.03, math.cos(a) * radius) for a in np.linspace(0, 2 * math.pi, 15)[:-1]]
    kit.tube(ring, thick, 5, closed=True)
    for k in range(spokes):
        a = 2 * math.pi * k / spokes
        kit.tube([(0, 0.02, 0), (math.sin(a) * radius, 0.03, math.cos(a) * radius)], thick * 0.75, 4)
    kit.turned([(thick * 2.2, 0.0), (thick * 2.2, 0.05), (0.0, 0.055)], 8)


def drill(kit):
    """A drill on a pillar."""
    kit.use("iron", (0.6, 0.62, 0.6))
    kit.box((-0.3, 0.0, -0.35), (0.3, 0.12, 0.4), 0.02)
    kit.use("iron", BRIGHT)
    kit.tube([(0.0, 0.1, -0.18), (0.0, 1.95, -0.18)], 0.075, 9)
    kit.use("steel", MACHINE)
    kit.box((-0.28, 0.82, -0.25), (0.28, 0.9, 0.34), 0.015)
    kit.box((-0.16, 1.55, -0.34), (0.16, 2.0, 0.3), 0.05)
    with kit.at(0.0, 2.0, -0.05):
        kit.turned([(0.2, 0.0), (0.22, 0.04), (0.16, 0.16), (0.0, 0.2)], 12)
    kit.use("iron", BRIGHT)
    kit.tube([(0.0, 1.55, 0.14), (0.0, 1.1, 0.14)], 0.03, 6)
    kit.tube([(0.16, 1.72, 0.1), (0.36, 1.86, 0.3)], 0.014, 4)


def cog(kit, radius=0.5, thick=0.12, count=20):
    """A cast wheel with teeth, flat on the ground around the origin."""
    kit.use("iron", CAST)
    kit.turned([(radius * 0.84, 0.0), (radius, 0.0), (radius, thick), (radius * 0.84, thick), (radius * 0.84, 0.0)],
               count)
    for k in range(count):
        with kit.at(turn=k * 360.0 / count):
            kit.box((-radius * 0.07, 0.01, radius - 0.01), (radius * 0.07, thick - 0.01, radius * 1.1), 0.0)
    for k in range(5):
        with kit.at(turn=k * 72.0):
            kit.box((-radius * 0.09, thick * 0.25, radius * 0.1), (radius * 0.09, thick * 0.75, radius * 0.86), 0.0, 2)
    kit.turned([(radius * 0.22, 0.0), (radius * 0.22, thick * 1.2), (radius * 0.1, thick * 1.2), (radius * 0.1, 0.0)],
               12)


def hanging_lamp(kit, x, y, z, drop):
    with kit.at(x, y - drop, z):
        kit.use("iron", (0.3, 0.3, 0.3))
        kit.tube([(0, 0.1, 0), (0, drop, 0)], 0.012, 4)
        kit.use("plain", (0.24, 0.36, 0.33))
        kit.turned([(0.25, -0.06), (0.23, -0.03), (0.09, 0.05), (0.03, 0.12), (0.0, 0.12)], 12)
        kit.use("plain", (0.9, 0.9, 0.86))
        kit.turned([(0.0, 0.02), (0.09, 0.02), (0.25, -0.06)][::-1], 12)
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        kit.turned([(0.0, -0.14), (0.06, -0.1), (0.07, -0.03), (0.0, 0.03)], 8)


def hall(walls, kit, half, high, deep):
    """The fitting shop behind an open door, its front wall at z = 0."""
    _faces(kit, half, high, deep)
    with kit.light(0.0):
        # A wide window at the back, lit by the works behind it.
        kit.use("timber", (0.8, 0.78, 0.72))
        b.pane(kit, -2.6, 1.9, 2.6, 3.9, -deep + 0.02)
        kit.use("plain", (0.8, 0.8, 0.76))
        for x in np.linspace(-2.6, 2.6, 8):
            kit.box((x - 0.035, 1.9, -deep + 0.02), (x + 0.035, 3.9, -deep + 0.08), 0.0, 1)
        for y in np.linspace(1.9, 3.9, 4):
            kit.box((-2.65, y - 0.035, -deep + 0.02), (2.65, y + 0.035, -deep + 0.08), 0.0, 0)
        # Beams, and the girder with the hoist.
        kit.use("timber", (0.7, 0.6, 0.48))
        for z in (-1.6, -4.0, -6.4, -8.8):
            kit.box((-half, high - 0.3, z - 0.1), (half, high - 0.02, z + 0.1), 0.0, 0)
        kit.use("steel", (0.86, 0.68, 0.26))
        kit.box((-0.09, high - 0.62, -deep + 0.4), (0.09, high - 0.3, -0.5), 0.0, 2)
        with kit.at(0.0, high - 0.66, -3.3):
            kit.use("steel", (0.42, 0.45, 0.46))
            kit.box((-0.17, -0.3, -0.22), (0.17, 0.02, 0.22), 0.03)
            kit.use("iron", (0.8, 0.78, 0.75))
            for x in (-0.05, 0.05):
                kit.tube([(x, -0.3, 0.0), (x, -1.5, 0.0)], 0.013, 4)
            kit.tube([(0, -1.5, 0), (0, -1.66, 0), (0.07, -1.74, 0), (0.05, -1.84, 0), (-0.05, -1.82, 0)], 0.022, 5)
            with kit.at(0.0, -2.3, -0.06, tilt=90, turn=14):
                cog(kit, 0.46, 0.13)
            kit.use("rope", (0.8, 0.75, 0.62))
            for x in (-0.25, 0.25):
                kit.tube([(0, -1.82, 0), (x, -2.02, 0)], 0.014, 4)
        # The shaft under the beams and its wheels.
        kit.use("iron", (0.78, 0.76, 0.73))
        y = high - 0.75
        kit.tube([(-half + 1.45, y, -0.9), (-half + 1.45, y, -deep + 0.5)], 0.035, 7)
        for z, r in ((-3.6, 0.3), (-5.1, 0.22), (-7.0, 0.34), (-2.2, 0.2)):
            with kit.at(-half + 1.45, y, z, tilt=90):
                kit.use("iron", (0.55, 0.5, 0.46))
                kit.turned([(r, -0.09), (r, 0.09), (r - 0.05, 0.09), (r - 0.05, -0.09), (r, -0.09)], 14)
                kit.box((-r, -0.02, -0.03), (r, 0.02, 0.03), 0.0)
        # Machines at the left, benches at the right.
        with kit.at(-half + 1.3, 0.0, -2.6, turn=74):
            lathe(kit)
        with kit.at(-half + 1.2, 0.0, -6.1, turn=80):
            lathe(kit, 2.2)
        with kit.at(-half + 0.9, 0.0, -8.4, turn=60):
            drill(kit)
        with kit.at(half - 0.06, 0.0, -2.7, turn=-90), kit.at(0.0, 0.0, 0.74):
            workbench(kit, 3.6)
        with kit.at(half - 0.06, 0.0, -6.6, turn=-90), kit.at(0.0, 0.0, 0.74):
            workbench(kit, 3.0)
        with kit.at(half - 1.3, 0.0, -8.6, turn=-20):
            drill(kit)
        with kit.at(1.55, 0.0, -5.0):
            cargo.crate(kit, (0.9, 0.6, 0.7), 0.9, lid=False)
        with kit.at(-1.5, 0.0, -8.9, tilt=78):
            cog(kit, 0.62, 0.14, 22)
        with kit.at(-half + 1.75, 0.0, -0.75, turn=30):
            cog(kit, 0.4, 0.1, 18)
            with kit.at(0.05, 0.1, 0.06, turn=12):
                cog(kit, 0.3, 0.1, 16)
        for x, z in ((-1.5, -2.4), (1.5, -4.6), (-1.5, -7.0)):
            hanging_lamp(kit, x, high, z, 1.15)


def hall_lamps(high):
    """The lamps in there as seen from the middle of its door."""
    return [((x, high - 1.35, z), power) for x, z, power in ((-1.5, -2.4, 0.5), (1.5, -4.6, 0.55), (-1.5, -7.0, 0.5))]


def store(kit):
    """Shelves with goods behind a loading door, whose sill is at y = 0."""
    with kit.light(0.0):
        b.room(kit, -1.9, 1.9, 2.9, 4.2)
        kit.use("timber", (0.72, 0.6, 0.45))
        for y in (0.15, 0.95, 1.75):
            kit.box((-1.8, y, -3.9), (1.8, y + 0.05, -3.2), 0.0, 0)
        for x in (-1.8, -0.6, 0.6, 1.8):
            kit.box((x - 0.04, 0.0, -3.9), (x + 0.04, 2.5, -3.2), 0.0, 1)
        for i in range(10):
            x = -1.45 + 0.6 * (i % 5) + 0.12 * (i % 2)
            tone = [(0.74, 0.6, 0.42), (0.6, 0.66, 0.6), (0.72, 0.5, 0.36)][i % 3]
            kit.use("timber", tone)
            y = 0.2 if i < 5 else 1.0
            kit.box((x - 0.2, y, -3.75), (x + 0.2, y + 0.36 + 0.14 * (i % 3), -3.3), 0.0)
        with kit.at(-0.85, 0.0, -1.7, turn=8):
            cargo.crate(kit, (0.9, 0.7, 0.7))
        with kit.at(0.75, 0.0, -2.1):
            cargo.sacks(kit)
        hanging_lamp(kit, 0.0, 2.9, -1.9, 0.55)
