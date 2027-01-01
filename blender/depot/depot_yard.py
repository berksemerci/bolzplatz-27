# SPDX-License-Identifier: GPL-2.0-or-later
"""What stands in the yard of the depot: masts with brackets and the wires
over the tracks, the stop with its shelter, and the store of the track gang:
wheel sets, rails, sand, drums of cable. Imported by depot_all.py."""
import math

import numpy as np

import buildings as b
import depot_cars as cars
import depot_ground as ground
import depot_plan as p
import quay

MAST = (0.3, 0.4, 0.37)
CREAM = (0.93, 0.9, 0.82)
RUST = (0.72, 0.5, 0.38)


# --- masts and wires ---------------------------------------------------------------------

def mast(kit, arms=(1, -1), lamp=True, high=6.9):
    """A mast between two tracks that carries a wire on each side, along z."""
    kit.density = 0.0
    kit.use("iron", MAST)
    kit.turned([(0.2, -0.05), (0.2, 0.12), (0.15, 0.2), (0.13, 1.0), (0.155, 1.05), (0.115, 1.1), (0.1, 4.2),
                (0.12, 4.25), (0.085, 4.3), (0.075, high - 0.2), (0.11, high - 0.15), (0.05, high - 0.05),
                (0.09, high + 0.04),
                (0.0, high + 0.14)], 10)
    y = p.WIRE + 0.62
    for s in arms:
        kit.use("iron", MAST)
        kit.tube([(0.0, y, 0.0), (0.0, y + 0.05, s * 2.25)], 0.032, 6)
        kit.beam((0.0, y + 0.75, 0.0), (0.0, y + 0.08, s * 1.9), 0.02, 0.02, 0.0)
        # A curl of iron under the arm.
        curl = [(0.0, y - 0.7 + 0.6 * t, s * (0.1 + 0.75 * math.sin(t * 1.5))) for t in np.linspace(0, 1, 7)]
        kit.tube(curl, 0.016, 5)
        kit.tube([(0.0, y - 0.25 + 0.13 * math.cos(a), s * (0.38 + 0.13 * math.sin(a)))
                  for a in np.linspace(0, 2 * math.pi, 11)[:-1]], 0.012, 4, closed=True)
        # The insulator and the clamp that holds the wire.
        kit.use("plain", (0.5, 0.26, 0.16))
        with kit.at(0.0, y - 0.3, s * 1.75):
            kit.turned([(0.0, 0.0), (0.045, 0.02), (0.06, 0.09), (0.035, 0.13), (0.055, 0.2), (0.02, 0.3)], 8)
        kit.use("iron", MAST)
        kit.tube([(0.0, y - 0.3, s * 1.75), (0.0, p.WIRE + 0.02, s * 1.75)], 0.014, 4, caps=False)
    if lamp:
        for s in arms:
            with kit.at(0.0, y + 0.02, s * 2.25):
                _shade(kit)


def _shade(kit):
    """A wide shade of enamel with its lamp, hung from above."""
    kit.use("iron", MAST)
    kit.tube([(0.0, 0.03, 0.0), (0.0, -0.1, 0.0)], 0.022, 5, caps=False)
    kit.use("steel", (0.22, 0.34, 0.31))
    kit.turned([(0.34, -0.36), (0.32, -0.32), (0.14, -0.22), (0.08, -0.1), (0.0, -0.08)], 14)
    kit.use("plain", (0.9, 0.9, 0.86))
    kit.turned([(0.1, -0.24), (0.34, -0.36)], 14)
    kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
    kit.turned([(0.0, -0.44), (0.07, -0.42), (0.1, -0.36), (0.08, -0.28)], 10)


def wires(kit, masts):
    """Contact wires over the tracks, and the cross wires that hold those of
    the yard between the masts and the front of the shed."""
    kit.density = 0.0

    def wire(path, thick=0.014):
        kit.use("plain", (0.16, 0.15, 0.15))
        kit.tube(path, thick, 3, caps=False)

    for path in p.tracks()[:10]:
        at = [(x, p.WIRE, z) for x, z in path if z > p.FRONT - 0.5]
        if len(path) > 2:
            at.append((path[-2][0], p.WIRE - 0.25, p.FRONT + 0.1))
        wire(at)
    y = p.WIRE + 0.5
    for x in [p.SHED + p.BAY * i for i in range(p.BAYS + 1)]:
        m = min(masts, key=lambda q: abs(q - x))
        wire(quay.hang((m, y + 0.7, p.NEAR_TRACK - 1.75), (x, p.EAVE - 0.1, p.FRONT + 0.2), 0.16, 9), 0.011)
    # Along the fan, half way.
    wire([(-20.0, y - 0.35, -27.8), (20.0, y - 0.35, -27.8)], 0.011)
    for x in (-20.0, 20.0):
        kit.use("iron", MAST)
        kit.tube([(x, 0.0, -27.8), (x, 6.4, -27.8)], [0.12, 0.08], 8)
        with kit.at(x, 6.4, -27.8):
            kit.turned([(0.08, 0.0), (0.12, 0.05), (0.0, 0.16)], 8)


# --- the stop ----------------------------------------------------------------------------------

def shelter(kit, wide=5.4):
    """A roof like a wing on three posts, seats on both sides of a screen, and
    a board for the timetable that has nothing on it."""
    kit.density = 0.0
    for x in (-wide / 2 + 0.7, 0.0, wide / 2 - 0.7):
        kit.use("steel", MAST)
        kit.box((x - 0.045, 0.0, -0.045), (x + 0.045, 2.5, 0.045), 0.01, 1)
        for s in (-1, 1):
            kit.beam((x, 2.1, 0.0), (x, 2.62 + 0.06 * (s > 0), s * 0.85), 0.04, 0.05, 0.0)
    # The roof rises to both sides from a gutter in the middle.
    kit.use("plain", CREAM)
    edge = [(-1.28, 2.84), (-0.5, 2.66), (0.0, 2.58), (0.5, 2.66), (1.28, 2.88)]
    kit.surface([[(-wide / 2, y, -z), (wide / 2, y, -z)] for z, y in edge])
    kit.surface([[(-wide / 2, y - 0.07, -z), (wide / 2, y - 0.07, -z)] for z, y in edge], flip=True)
    kit.use("plain", (1, 1, 1), "accent")
    for s, y in ((-1, 2.84), (1, 2.88)):
        kit.box((-wide / 2 - 0.02, y - 0.13, -s * 1.28 - 0.02), (wide / 2 + 0.02, y + 0.03, -s * 1.28 + 0.02), 0.0, 0)
    for s in (-1, 1):
        for (z0, y0), (z1, y1) in zip(edge, edge[1:]):
            kit.beam((s * wide / 2, y0 - 0.03, -z0), (s * wide / 2, y1 - 0.03, -z1), 0.04, 0.16, 0.0)
    # A screen of boards below and glass above, between the seats.
    for i in range(round((wide - 1.4) / 0.13)):
        x = -wide / 2 + 0.7 + i * 0.13
        kit.use("timber", (0.72, 0.56, 0.4)).shade(0.08)
        kit.box((x + 0.004, 0.18, -0.02), (x + 0.126, 1.02, 0.02), 0.0, 1)
    kit.use("steel", MAST)
    kit.box((-wide / 2 + 0.7, 1.02, -0.035), (wide / 2 - 0.7, 1.08, 0.035), 0.0, 0)
    for side in (-1, 1):
        for i in range(4):
            kit.use("timber", (0.78, 0.6, 0.42)).shade(0.08)
            z = side * (0.14 + i * 0.1)
            kit.box((-wide / 2 + 0.8, 0.43, z - 0.042), (wide / 2 - 1.9, 0.46, z + 0.042), 0.0, 0)
        kit.use("iron", MAST)
        for x in (-wide / 2 + 1.1, -0.35, wide / 2 - 2.1):
            kit.box((x - 0.025, 0.0, side * 0.36 - 0.02), (x + 0.025, 0.43, side * 0.36 + 0.02), 0.0, 1)
            kit.box((x - 0.02, 0.38, min(0, side * 0.48)), (x + 0.02, 0.43, max(0, side * 0.48)), 0.0, 2)
    for s in (-1, 1):
        with kit.at(wide / 2 - 1.25, 1.16, s * 0.05, turn=0 if s > 0 else 180):
            kit.use("plain", MAST)
            kit.box((-0.42, 0.0, -0.02), (0.42, 0.98, 0.02), 0.0, 1)
            kit.use("plain", (0.95, 0.94, 0.89))
            cars._flat(kit, -0.37, 0.05, 0.37, 0.78, 0.024)
            kit.use("plain", (1, 1, 1), "accent")
            cars._flat(kit, -0.37, 0.81, 0.37, 0.93, 0.024)
            # The hours as lines, which is all one sees of it from here.
            kit.use("plain", (0.5, 0.52, 0.52))
            for i in range(9):
                cars._flat(kit, -0.3, 0.12 + i * 0.07, 0.3, 0.135 + i * 0.07, 0.027)
    kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
    for x in (-1.1, 1.1):
        kit.box((x - 0.5, 2.47, -0.05), (x + 0.5, 2.52, 0.05), 0.0, 0)


def clock(kit):
    """A clock with two faces on a post."""
    kit.density = 0.0
    kit.use("iron", MAST)
    kit.turned([(0.15, 0.0), (0.15, 0.08), (0.1, 0.16), (0.085, 0.8), (0.11, 0.85), (0.06, 0.92), (0.05, 2.9),
                (0.08, 2.95),
                (0.04, 3.02)], 10)
    for s in (-1, 1):
        with kit.at(0.0, 3.36, 0.0, turn=0 if s > 0 else 180):
            with kit.at(tilt=90):
                kit.use("iron", MAST)
                kit.turned([(0.37, 0.0), (0.37, 0.12), (0.34, 0.14), (0.32, 0.1)], 22)
                kit.use("plain", (0.96, 0.95, 0.9))
                kit.disc(0.33, 0.1, 22)
            kit.use("plain", (0.12, 0.13, 0.14))
            for i in range(12):
                with kit.at(roll=i * 30.0):
                    kit.box((-0.012, 0.25, 0.1), (0.012, 0.31, 0.106), 0.0, 1)
            for turn, long, wide in ((-220.0, 0.17, 0.03), (-120.0, 0.25, 0.02)):
                with kit.at(roll=turn):
                    kit.box((-wide / 2, -0.04, 0.107), (wide / 2, long, 0.114), 0.0, 1)


def stop_sign(kit):
    """The sign of a stop: a round plate with a tram on it, a number below."""
    kit.density = 0.0
    kit.use("steel", (0.6, 0.62, 0.62))
    kit.tube([(0.0, 0.0, 0.0), (0.0, 2.7, 0.0)], 0.03, 7)
    for s in (-1, 1):
        with kit.at(0.0, 2.45, 0.0, turn=0 if s > 0 else 180):
            with kit.at(tilt=90):
                kit.use("plain", (1, 1, 1), "accent")
                kit.turned([(0.3, -0.01), (0.3, 0.035), (0.0, 0.035)], 22)
            kit.use("plain", (0.96, 0.95, 0.9))
            for x0, y0, x1, y1 in ((-0.17, -0.1, 0.17, 0.06), (-0.17, 0.09, 0.17, 0.12), (-0.01, 0.12, 0.01, 0.19),
                                   (-0.12, 0.18, 0.12, 0.2)):
                cars._flat(kit, x0, y0, x1, y1, 0.04)
            for x in (-0.17, -0.06, 0.05, 0.155):
                cars._flat(kit, x, 0.05, x + 0.015, 0.1, 0.04)
            for x in (-0.09, 0.09):
                cars._flat(kit, x - 0.035, -0.15, x + 0.035, -0.1, 0.04)
            kit.use("plain", (0.95, 0.94, 0.89))
            kit.box((-0.2, -0.68, 0.02), (0.2, -0.38, 0.045), 0.0, 1)
            cars.figures(kit, 7, 0.0, -0.64, 0.21, 0.047)


# --- the store of the track gang ---------------------------------------------------------

def wheelset(kit, turn=0.0):
    """Two wheels on their axle, on the ground or on rails along x."""
    kit.density = 0.0
    with kit.at(turn=turn):
        for s in (-1, 1):
            with kit.at(0.0, 0.34, s * 0.62, turn=0 if s > 0 else 180):
                cars.wheel(kit, sides=18)
        kit.use("iron", (0.85, 0.7, 0.58))
        with kit.at(0.0, 0.34, 0.0, tilt=90):
            kit.turned([(0.0, -0.82), (0.05, -0.82), (0.05, -0.55), (0.075, -0.5), (0.075, -0.1), (0.24, -0.08),
                        (0.26, 0.0),
                        (0.24, 0.08), (0.075, 0.1), (0.075, 0.5), (0.05, 0.55), (0.05, 0.82), (0.0, 0.82)], 14)


def rail_rack(kit, long=6.0, rows=3):
    """Spare rails on trestles of old sleepers."""
    kit.density = 0.0
    for x in (-long * 0.36, 0.0, long * 0.36):
        kit.use("timber", (0.44, 0.36, 0.3)).shade(0.1)
        kit.box((x - 0.12, 0.0, -0.6), (x + 0.12, 0.2, 0.6), 0.014, 2)
    for layer in range(rows):
        y = 0.2 + layer * 0.2
        for i in range(6 - layer):
            z = (i - (5 - layer) / 2) * 0.19
            out = kit.between(-0.14, 0.14)
            kit.use("iron", RUST).shade(0.16)
            kit.box((-long / 2 + out, y, z - 0.065), (long / 2 + out, y + 0.018, z + 0.065), 0.0, 0)
            kit.box((-long / 2 + out, y + 0.018, z - 0.012), (long / 2 + out, y + 0.12, z + 0.012), 0.0, 0)
            kit.box((-long / 2 + out, y + 0.11, z - 0.035), (long / 2 + out, y + 0.155, z + 0.035), 0.0, 0)
        if layer < rows - 1:
            kit.use("timber", (0.6, 0.48, 0.35))
            for x in (-long * 0.33, long * 0.33):
                kit.box((x - 0.05, y + 0.155, -0.5), (x + 0.05, y + 0.2, 0.5), 0.0, 2)


def sleepers(kit, rows=4):
    """Old sleepers stacked crosswise."""
    kit.density = 0.0
    for i in range(rows):
        for k in range(5):
            kit.use("timber", (0.42, 0.34, 0.28)).shade(0.2)
            at = -0.62 + k * 0.31
            if i % 2:
                kit.box((at - 0.12, i * 0.16, -0.9), (at + 0.12, (i + 1) * 0.16 - 0.006, 0.9), 0.012, 2)
            else:
                kit.box((-1.2, i * 0.16, at - 0.12), (1.2, (i + 1) * 0.16 - 0.006, at + 0.12), 0.012, 0)


def sand_box(kit):
    """A chest with a slanting lid for the sand that helps wheels to grip; its
    lid is up and a shovel stands in it."""
    kit.density = 0.0
    kit.use("timber", MAST)
    for s in (-1, 1):
        for i in range(4):
            kit.use("timber", (0.36, 0.47, 0.42)).shade(0.08)
            high = 0.72 if s < 0 else 0.56
            kit.box((-0.75, 0.06 + i * high / 4, s * 0.4 - 0.02),
                    (0.75, 0.06 + (i + 1) * high / 4 - 0.008, s * 0.4 + 0.02),
                    0.0, 0)
        kit.use("timber", (0.33, 0.43, 0.39))
        kit.box((s * 0.75 - 0.02, 0.06, -0.4), (s * 0.75 + 0.02, 0.62, 0.4), 0.0, 1)
    kit.use("plaster", (0.86, 0.72, 0.5))
    kit.surface([[(-0.72, 0.5, 0.38), (-0.3, 0.52, 0.38), (0.3, 0.5, 0.38), (0.72, 0.46, 0.38)],
                 [(-0.72, 0.56, 0.0), (-0.3, 0.7, 0.0), (0.3, 0.66, 0.0), (0.72, 0.52, 0.0)],
                 [(-0.72, 0.6, -0.38), (-0.3, 0.66, -0.38), (0.3, 0.64, -0.38), (0.72, 0.58, -0.38)]])
    with kit.at(0.0, 0.79, -0.42, tilt=-62):
        kit.use("timber", (0.36, 0.47, 0.42))
        kit.box((-0.79, 0.0, 0.0), (0.79, 0.03, 0.86), 0.008, 0)
    kit.use("timber", (0.7, 0.55, 0.38))
    kit.tube([(0.34, 0.6, 0.05), (0.5, 1.3, 0.2)], 0.018, 5)


def sand_heap(kit, size=1.3):
    kit.density = 0.0
    kit.use("plaster", (0.86, 0.72, 0.5))
    rows = []
    for t in np.linspace(1.0, 0.0, 6):
        row = []
        for a in np.linspace(0, 2 * math.pi, 15)[:-1]:
            r = size * t * (1.0 + 0.1 * math.sin(a * 2 + 1.0) + 0.05 * math.sin(a * 5))
            row.append((math.sin(a) * r, -0.05 + size * 0.5 * (1 - t) ** 0.85 * (1 + 0.06 * math.sin(a * 3)),
                        math.cos(a) * r * 0.8))
        rows.append(row)
    kit.surface(rows, closed_u=True)


def jack(kit, lift=0.95):
    """A jack on three feet that lifts a car by a screw."""
    kit.density = 0.0
    paint = (0.86, 0.66, 0.22)
    kit.use("steel", paint)
    kit.box((-0.34, 0.0, -0.3), (0.34, 0.07, 0.3), 0.012, 0)
    for z in (-0.16, 0.16):
        kit.box((-0.06, 0.07, z - 0.045), (0.06, 2.1, z + 0.045), 0.01, 1)
    kit.box((-0.12, 2.1, -0.24), (0.12, 2.26, 0.24), 0.015, 2)
    kit.use("iron", (0.9, 0.9, 0.88))
    kit.tube([(0.0, 0.07, 0.0), (0.0, 2.4, 0.0)], 0.035, 7)
    kit.use("steel", (0.3, 0.31, 0.32))
    kit.box((-0.1, lift + 0.2, -0.13), (0.1, lift + 0.46, 0.13), 0.015, 1)
    kit.box((0.08, lift + 0.32, -0.08), (0.62, lift + 0.44, 0.08), 0.01, 0)
    with kit.at(0.0, 2.4, 0.0):
        kit.turned([(0.0, 0.0), (0.2, 0.0), (0.2, 0.04), (0.0, 0.06)], 12)


def trestle(kit):
    kit.density = 0.0
    kit.use("timber", (0.62, 0.48, 0.34))
    kit.box((-0.6, 0.66, -0.06), (0.6, 0.78, 0.06), 0.01, 0)
    for x in (-0.48, 0.48):
        for s in (-1, 1):
            kit.beam((x, 0.68, 0.0), (x + math.copysign(0.06, x), 0.0, s * 0.26), 0.05, 0.07, 0.0)


def cabinet(kit, high=1.15):
    """A grey box of the electricity with two doors."""
    kit.density = 0.0
    kit.use("concrete", (0.7, 0.68, 0.64))
    kit.box((-0.45, -0.05, -0.2), (0.45, 0.1, 0.2), 0.012, 0)
    kit.use("steel", (0.56, 0.6, 0.58))
    kit.box((-0.42, 0.1, -0.17), (0.42, high, 0.17), 0.015, 1)
    kit.box((-0.47, high, -0.22), (0.47, high + 0.05, 0.22), 0.012, 0)
    kit.use("plain", (0.2, 0.22, 0.22))
    kit.box((-0.005, 0.14, 0.168), (0.005, high - 0.04, 0.174), 0.0, 1)
    kit.use("plain", (0.9, 0.74, 0.22))
    kit.add([(0.12, high - 0.42, 0.176), (0.32, high - 0.42, 0.176), (0.22, high - 0.24, 0.176)], [[0, 1, 2]],
            [(0, 0), (1, 0), (0.5, 1)])


def light_signal(kit):
    """A small signal for the cars at the switch: a bar of white light."""
    kit.density = 0.0
    kit.use("steel", MAST)
    kit.tube([(0.0, 0.0, 0.0), (0.0, 2.2, 0.0)], 0.04, 7)
    kit.use("plain", (0.1, 0.1, 0.11))
    for s in (-1, 1):
        kit.box((-0.14, 2.1, 0.03 * s - 0.06), (0.14, 2.75, 0.03 * s + 0.06), 0.015, 1)
    kit.use("plain", (1.0, 0.97, 0.92), "lamp")
    with kit.at(0.0, 2.43, 0.092, tilt=90):
        kit.disc(0.045, 0.0, 10)


def bicycle_stand(kit, count=5, gap=0.55):
    kit.density = 0.0
    kit.use("steel", (0.6, 0.62, 0.62))
    for i in range(count):
        x = (i - (count - 1) / 2) * gap
        kit.tube([(x, 0.0, 0.25), (x, 0.55, 0.25), (x, 0.62, 0.15), (x, 0.62, -0.05), (x, 0.0, -0.2)], 0.018, 5)
    kit.tube([(-count * gap / 2, 0.04, 0.25), (count * gap / 2, 0.04, 0.25)], 0.02, 5)


def fence(kit, x0, x1, high=1.5, wire=True):
    """Posts of concrete with wires, as along railways, its line at z 0."""
    kit.density = 0.0
    count = max(1, round((x1 - x0) / 2.6))
    for i in range(count + 1):
        x = x0 + (x1 - x0) * i / count
        kit.use("concrete", (0.78, 0.76, 0.71)).shade(0.08)
        kit.box((x - 0.06, -0.1, -0.06), (x + 0.06, high, 0.06), 0.014, 1)
    kit.use("steel", (0.5, 0.52, 0.52))
    for k in range(5):
        y = 0.2 + k * (high - 0.3) / 4
        kit.tube([(x0, y, 0.0), (x1, y, 0.0)], 0.008, 3, caps=False)


def gate_lamp(kit, high=4.6):
    """A lamp on a mast of its own."""
    kit.density = 0.0
    kit.use("iron", MAST)
    kit.turned([(0.16, -0.05), (0.16, 0.1), (0.12, 0.18), (0.1, 0.9), (0.12, 0.95), (0.075, 1.0), (0.055, high)], 9)
    kit.tube([(0.0, high - 0.1, 0.0), (0.0, high + 0.25, 0.1), (0.0, high + 0.36, 0.4), (0.0, high + 0.34, 0.75)],
             0.028, 6)
    with kit.at(0.0, high + 0.32, 0.75):
        _shade(kit)


def column(kit):
    """A round column for posters. On them are shapes and no words."""
    kit.density = 0.0
    kit.use("concrete", (0.78, 0.76, 0.71))
    kit.turned([(0.78, -0.05), (0.78, 0.18), (0.68, 0.24), (0.66, 0.3)], 20)
    kit.use("plaster", (0.84, 0.8, 0.7))
    kit.turned([(0.62, 0.28), (0.62, 2.65)], 20)
    kit.use("steel", MAST)
    kit.turned([(0.62, 2.62), (0.78, 2.66), (0.8, 2.74), (0.7, 2.86), (0.42, 3.05), (0.3, 3.1), (0.28, 3.24),
                (0.34, 3.28),
                (0.2, 3.42), (0.0, 3.48)], 20)
    grounds = [(0.9, 0.84, 0.66), (0.34, 0.5, 0.56), (0.86, 0.5, 0.34), (0.44, 0.54, 0.4), (0.9, 0.87, 0.8),
               (0.72, 0.6, 0.36)]

    def sheet(a0, a1, y0, y1, out, paint):
        kit.use("plain", paint)
        turns = np.linspace(a0, a1, max(2, round((a1 - a0) / 0.3) + 1))
        kit.surface([[(math.sin(a) * out, y, math.cos(a) * out) for a in turns] for y in (y0, y1)])

    at = 0.0
    for i in range(7):
        wide = (0.72, 0.9, 0.62)[i % 3]
        y0, y1 = (0.75, 2.0) if i % 2 else (0.95, 2.4)
        ground_, other = grounds[i % 6], grounds[(i + 2) % 6]
        sheet(at, at + wide, y0, y1, 0.628, ground_)
        if i % 3 == 0:
            for k in range(3):
                sheet(at + 0.12, at + wide - 0.12, y0 + 0.2 + k * 0.3, y0 + 0.36 + k * 0.3, 0.632, other)
        elif i % 3 == 1:
            m, r = at + wide / 2, 0.34
            ring = [(m + math.cos(a) * r / 0.63 * 0.8, (y0 + y1) / 2 + math.sin(a) * r * 0.8)
                    for a in np.linspace(0, 2 * math.pi, 13)[:-1]]
            kit.use("plain", other)
            kit.add([(math.sin(a) * 0.636, y, math.cos(a) * 0.636) for a, y in [(m, (y0 + y1) / 2)] + ring],
                    [[0, k + 1, (k + 1) % 12 + 1] for k in range(12)], [(0, 0), (0.1, 0), (0.1, 0.1)] * 12)
        else:
            sheet(at + 0.1, at + wide * 0.5, y0 + 0.15, y1 - 0.5, 0.632, other)
            sheet(at + wide * 0.5, at + wide - 0.08, y0 + 0.5, y1 - 0.12, 0.632, grounds[(i + 4) % 6])
        at += wide + 0.16


def hydrant(kit):
    """A post for water with a hose that somebody left lying."""
    kit.density = 0.0
    kit.use("plain", (0.6, 0.2, 0.16))
    kit.turned([(0.16, 0.0), (0.16, 0.08), (0.1, 0.14), (0.1, 0.62), (0.13, 0.66), (0.13, 0.72), (0.08, 0.84),
                (0.0, 0.88)], 11)
    for s in (-1, 1):
        kit.tube([(0.0, 0.52, 0.0), (s * 0.2, 0.52, 0.0)], 0.05, 7)
    kit.use("rubber")
    path = [(0.2, 0.5, 0.0), (0.34, 0.4, 0.04), (0.42, 0.1, 0.1), (0.6, 0.03, 0.25)]
    for i in range(34):
        a = i * 0.52
        r = 0.34 + 0.1 * math.sin(i * 0.9)
        path.append((1.1 + math.cos(a + 3.0) * r, 0.03 + 0.012 * (i // 12), 0.45 + math.sin(a + 3.0) * r))
    path += [(1.9, 0.03, 0.9), (2.5, 0.03, 0.7), (3.0, 0.03, 1.0)]
    kit.tube(path, 0.028, 5)
