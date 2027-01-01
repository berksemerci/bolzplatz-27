# SPDX-License-Identifier: GPL-2.0-or-later
"""What stands behind and around the underpass: the bank of a railway with a
train on it, blocks of flats, walls and garages along the side streets.
Imported by underpass_all.py."""
import math

import numpy as np

import buildings as b
import quay
import underpass_bridge as bridge
import underpass_life as life
import underpass_plan as p

FRAME = (0.8, 0.8, 0.77)
## What the blocks are plastered with: the colours of the ground's houses, and
## greys of their own.
LOOKS = [("wall", (1, 1, 1)), ("own", (0.72, 0.7, 0.66)), ("wall_2", (1, 1, 1)), ("own", (0.62, 0.64, 0.65)),
         ("wall", (0.9, 0.92, 0.94)), ("own", (0.78, 0.74, 0.66))]
FLOOR = 2.85


def _quad(kit, x0, y0, x1, y1, z):
    kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
            [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


def _opening(kit, x, y, wide, high, z=0.02, bars=1):
    """A window as one sees it from across the street."""
    a, c = x - wide / 2, x + wide / 2
    b.pane(kit, a, y, c, y + high, z)
    kit.use("plain", FRAME)
    for x0, x1 in ((a - 0.05, a + 0.04), (c - 0.04, c + 0.05)):
        _quad(kit, x0, y - 0.05, x1, y + high + 0.05, z + 0.015)
    for y0, y1 in ((y - 0.07, y + 0.04), (y + high - 0.04, y + high + 0.05)):
        _quad(kit, a, y0, c, y1, z + 0.015)
    for k in range(1, bars + 1):
        at = a + wide * k / (bars + 1)
        _quad(kit, at - 0.025, y, at + 0.025, y + high, z + 0.012)


def block(kit, wide, floors, seed, density=1.6, deep=12.0, balconies=True, back=False):
    """A block of flats: bays with windows, bays with balconies, and a stair
    behind a strip of glass where the light is always on."""
    rng = np.random.default_rng(seed)
    by, paint = LOOKS[int(rng.integers(len(LOOKS)))]
    half, high = wide / 2, floors * FLOOR + 1.1
    with kit.light(density):
        b.wall(kit, -half, half, 0.0, high, layer="plaster", by=by, paint=paint)
        for s in (-1, 1):
            with kit.at(s * half, 0.0, -deep / 2, turn=90 * s):
                b.wall(kit, -deep / 2, deep / 2, 0.0, high, layer="plaster", by=by, paint=paint)
    with kit.light(min(density, 0.5)):
        if back:
            with kit.at(0.0, 0.0, -deep, turn=180):
                b.wall(kit, -half, half, 0.0, high, layer="plaster", by=by, paint=paint)
        kit.use("rubber", (0.7, 0.7, 0.7))
        kit.add([(-half, high - 0.3, 0.0), (half, high - 0.3, 0.0), (half, high - 0.3, -deep),
                 (-half, high - 0.3, -deep)], [[0, 1, 2, 3]],
                [(-half, 0), (half, 0), (half, deep), (-half, deep)], [(0, 0), (wide, 0), (wide, deep), (0, deep)], [0],
                [(wide, deep)])
    with kit.light(0.0):
        kit.use("concrete", (0.72, 0.71, 0.68))
        kit.box((-half - 0.08, high - 0.02, -deep - 0.08), (half + 0.08, high + 0.1, 0.1), 0.0, 0)
        bays = max(3, round(wide / 3.1))
        step = wide / bays
        stair = int(rng.integers(1, bays - 1))
        kinds = ["open" if balconies and (i + int(rng.integers(2))) % 3 == 1 else "window" for i in range(bays)]
        tone = [(0.94, 0.94, 0.94), (0.66, 0.68, 0.69), (0.74, 0.66, 0.54)][int(rng.integers(3))]
        front = "second" if tone[0] > 0.9 else "own"
        for i, kind in enumerate(kinds):
            x = -half + step * (i + 0.5)
            if i == stair:
                # The stair: a strip of glass from the door to the roof.
                kit.use("plain", (0.2, 0.74, kit.between(0.0, 0.5)), "lit")
                _quad(kit, x - 0.55, 2.9, x + 0.55, high - 1.2, 0.02)
                kit.use("plain", FRAME)
                for k in range(floors * 2 - 1):
                    _quad(kit, x - 0.58, 2.9 + k * FLOOR / 2, x + 0.58, 2.97 + k * FLOOR / 2, 0.035)
                kit.use("plain", (0.3, 0.33, 0.34))
                _quad(kit, x - 0.6, 0.0, x + 0.6, 2.2, 0.03)
                kit.use("plain", (0.2, 0.0, 0.4), "lit")
                _quad(kit, x - 0.42, 0.9, x + 0.42, 2.05, 0.04)
                kit.use("concrete", (0.76, 0.75, 0.71))
                kit.box((x - 1.1, 2.4, 0.0), (x + 1.1, 2.55, 1.0), 0.0, 0)
                continue
            for f in range(floors):
                y = f * FLOOR + 1.0
                if kind == "open" and f > 0:
                    _opening(kit, x - 0.35, y - 0.75, 0.95, 2.1, bars=0)
                    _opening(kit, x + 0.72, y, 0.95, 1.35, bars=0)
                    kit.use("concrete", (0.76, 0.75, 0.71))
                    kit.box((x - step / 2 + 0.16, y - 0.98, 0.0), (x + step / 2 - 0.16, y - 0.84, 1.15), 0.0, 0)
                    kit.use("sheet", tone, front)
                    _quad(kit, x - step / 2 + 0.16, y - 0.84, x + step / 2 - 0.16, y + 0.14, 1.15)
                    for s, turn in ((-1, -90), (1, 90)):
                        with kit.at(x + s * (step / 2 - 0.16), 0.0, 0.575, turn=turn):
                            _quad(kit, -0.575, y - 0.84, 0.575, y + 0.14, 0.0)
                elif (f + i) % 2 or rng.random() < 0.85:
                    _opening(kit, x, y, 1.5 if (i + seed) % 2 else 1.9, 1.35, bars=1)
        # The house of the lift, pipes and an aerial.
        x = -half + step * (stair + 0.5)
        kit.use("plaster", (0.66, 0.66, 0.64))
        kit.box((x - 1.5, high, -deep * 0.6), (x + 1.5, high + 2.3, -deep * 0.25), 0.0, 0)
        kit.use("steel", (0.5, 0.52, 0.52))
        ax = x + rng.uniform(3.0, 6.0) * (1 if x < 0 else -1)
        kit.tube([(ax, high, -3.0), (ax, high + 3.2, -3.0)], 0.03, 4)
        for k in range(4):
            kit.tube([(ax - 0.5 + k * 0.06, high + 2.2 + k * 0.25, -3.0),
                      (ax + 0.5 - k * 0.06, high + 2.2 + k * 0.25, -3.0)], 0.015, 3)


def bank(land, kit):
    """The bank with its ballast, its tracks, masts and wires, and the tunnels
    through which the side streets go on."""
    foot, edge, far, high = p.BANK
    holes = (-34.6, 34.6)
    wide, tall = 3.4, 3.1
    reach = 230.0
    stops = [-reach, holes[0] - wide - 0.7, holes[0] + wide + 0.7, holes[1] - wide - 0.7, holes[1] + wide + 0.7, reach]
    for n in range(0, 6, 2):
        x0, x1 = stops[n], stops[n + 1]
        count = max(2, round((x1 - x0) / 6.0))
        rows = []
        for t in np.linspace(0.0, 1.0, 5):
            row = []
            for x in np.linspace(x0, x1, count + 1):
                wave = 0.18 * math.sin(x * 0.7 + t * 3) * math.sin(t * math.pi)
                row.append((x, high * t + wave, foot + (edge - foot) * t))
            rows.append(row)
        with land.light(3.0 if n == 2 else 1.0):
            land.use("lawn", (0.94, 0.9, 0.8))
            land.surface(rows)
    with land.light(1.2):
        land.use("ballast", (0.9, 0.88, 0.86))
        land.add([(-reach, high, edge), (reach, high, edge), (reach, high, far), (-reach, high, far)], [[0, 1, 2, 3]],
                 [(-reach, 0), (reach, 0), (reach, 8), (-reach, 8)],
                 [(0, 0), (2 * reach, 0), (2 * reach, 8), (0, 8)], [0],
                 [(2 * reach, 8.0)])
        land.use("lawn", (0.94, 0.9, 0.8))
        land.surface([[(x, y, z) for x in (reach, -reach)] for y, z in ((0.0, far - 4.0), (high, far))])
    with kit.light(0.0):
        for z in p.TRACKS:
            kit.use("concrete", (0.6, 0.58, 0.55))
            for x in np.arange(-72.0, 72.0, 1.3):
                kit.box((x - 0.13, high, z - 1.25), (x + 0.13, high + 0.09, z + 1.25), 0.0, 2)
            kit.use("steel", (0.6, 0.55, 0.5))
            for s in (-0.72, 0.72):
                kit.box((-reach, high + 0.08, z + s - 0.035), (reach, high + 0.22, z + s + 0.035), 0.0, 0)
        # A rail along its edge, masts and wires.
        kit.use("steel", (0.46, 0.49, 0.49))
        for x in np.arange(-72.0, 73.0, 3.0):
            kit.box((x - 0.03, high - 0.1, edge - 0.33), (x + 0.03, high + 1.05, edge - 0.27), 0.0, 1)
        for y in (0.55, 1.02):
            kit.tube([(-72.0, high + y, edge - 0.3), (72.0, high + y, edge - 0.3)], 0.025, 4, caps=False)
        for x in np.arange(-60.0, 61.0, 24.0):
            for z, s in ((edge - 0.9, -1), (far + 0.9, 1)):
                kit.use("steel", (0.46, 0.49, 0.49))
                kit.box((x - 0.1, high, z - 0.1), (x + 0.1, high + 6.6, z + 0.1), 0.0, 1)
                kit.tube([(x, high + 6.2, z), (x, high + 5.9, z + s * 2.0)], 0.035, 5)
                kit.tube([(x, high + 5.0, z), (x, high + 5.9, z + s * 1.9)], 0.03, 5)
        kit.use("plain", (0.14, 0.14, 0.15))
        for z in p.TRACKS:
            kit.tube([(-84.0, high + 5.1, z), (84.0, high + 5.1, z)], 0.014, 3, caps=False)
            for x in np.arange(-84.0, 84.0, 24.0):
                kit.tube(quay.hang((x, high + 6.0, z), (x + 24.0, high + 6.0, z), 0.65, 6), 0.012, 3, caps=False)
    # The mouths of the two tunnels: a frame of concrete, darkness, a lamp.
    for x in holes:
        outer = wide + 0.7
        with kit.light(6.0), kit.at(x, 0.0, foot + 0.1):
            b.wall(kit, -outer - 1.6, outer + 1.6, -0.1, high + 2.1, [(-wide, -0.1, wide, tall)], layer="concrete",
                   paint=bridge.CONCRETE, deep=0.5)
        with kit.light(5.0), kit.at(x, 0.0, 0.0):
            deep0, deep1 = foot - 0.4, far - 4.0
            long = deep0 - deep1
            for s, turn in ((-1, 90), (1, -90)):
                with kit.at(s * wide, 0.0, (deep0 + deep1) / 2, turn=turn):
                    kit.use("concrete", (0.72, 0.71, 0.68))
                    life.flat(kit, -long / 2, -0.1, long / 2, tall, 0.0)
            kit.add([(-wide, tall, deep1), (wide, tall, deep1), (wide, tall, deep0), (-wide, tall, deep0)],
                    [[0, 1, 2, 3]],
                    [(0, 0), (2 * wide, 0), (2 * wide, long), (0, long)],
                    [(0, 0), (2 * wide, 0), (2 * wide, long), (0, long)], [0],
                    [(2 * wide, long)])
        with kit.light(0.0), kit.at(x, 0.0, foot + 0.1):
            kit.use("concrete", bridge.WORN)
            kit.box((-outer - 1.7, high + 2.1, -0.6), (outer + 1.7, high + 2.24, 0.14), 0.0, 0)
            for z in (-2.5, -7.5):
                with kit.at(0.0, tall + 0.02, z):
                    bridge.tube_case(kit, 1.8)


def train(kit, x, z, cars=3):
    """A train of the suburbs that waits for its signal, its lights on. One
    looks through its windows at seats and poles."""
    long, half, floor = 17.5, 1.42, 1.15
    low, sill, top, roof = 0.55, floor + 0.85, floor + 1.85, floor + 2.55
    kit.density = 0.0
    for n in range(cars):
        with kit.at(x + n * (long + 0.5), p.BANK[3] + 0.22, z):
            a, c = -long / 2, long / 2
            doors = [a + 3.1, a + 7.2, c - 7.2, c - 3.1]
            for s, turn in ((1, 0), (-1, 180)):
                with kit.at(0.0, 0.0, s * half, turn=turn):
                    kit.use("plain", (0.86, 0.85, 0.8))
                    _quad(kit, a, floor - 0.1, c, sill, 0.0)
                    _quad(kit, a, top, c, roof, 0.0)
                    kit.use("plain", (0.94, 0.94, 0.94), "accent")
                    _quad(kit, a, floor + 0.3, c, floor + 0.55, 0.008)
                    kit.use("plain", (0.26, 0.28, 0.3))
                    _quad(kit, a, low, c, floor - 0.1, 0.0)
                    at = a
                    edges = [a]
                    for d in doors:
                        edges += [d - 0.68, d + 0.68]
                    edges.append(c)
                    for k, (u, v) in enumerate(zip(edges, edges[1:])):
                        door = k % 2 == 1
                        y0 = floor + 0.02 if door else sill
                        parts = 2 if door else max(1, round((v - u) / 1.6))
                        for m in range(parts):
                            u0, v0 = u + (v - u) * m / parts, u + (v - u) * (m + 1) / parts
                            kit.use("plain", (0.1, 0.78 + 0.05 * (m % 2), 0.2), "lit")
                            _quad(kit, u0 + 0.06, y0 + (0.9 if door else 0.0), v0 - 0.06, top, -0.03)
                            kit.use("plain", (0.62, 0.64, 0.64) if door else (0.3, 0.32, 0.33))
                            for at in (u0, v0 - 0.06):
                                _quad(kit, at, y0, at + 0.06, top, 0.006)
                            if door:
                                _quad(kit, u0 + 0.06, y0, v0 - 0.06, y0 + 0.9, 0.006)
                            elif k % 2 == 0:
                                # Backs of seats, dark before the light.
                                kit.use("plain", (0.16, 0.24, 0.3))
                                for q in (0.28, 0.72):
                                    at = u0 + (v0 - u0) * q
                                    _quad(kit, at - 0.2, y0, at + 0.2, y0 + 0.34, -0.022)
            kit.use("steel", (0.62, 0.64, 0.64))
            kit.surface([[(q, y, d) for q in (a, c)] for d, y in ((half, roof), (half * 0.8, roof + 0.28),
                                                                  (0.0, roof + 0.38),
                                                                 (-half * 0.8, roof + 0.28), (-half, roof))])
            for s, turn in ((1, 90), (-1, -90)):
                with kit.at(s * long / 2, 0.0, 0.0, turn=turn):
                    kit.use("plain", (0.86, 0.85, 0.8))
                    _quad(kit, -half, low, half, roof, 0.0)
                    outer = (n == 0 and s < 0) or (n == cars - 1 and s > 0)
                    kit.use("plain", (0.5, 0.0, 0.0), "glass")
                    _quad(kit, -half * 0.8, sill, half * 0.8, top + 0.1, 0.02)
                    if outer:
                        kit.use("plain", (1.0, 0.95, 0.85) if s > 0 else (0.8, 0.12, 0.08), "lamp")
                        for d in (-0.95, 0.95):
                            _quad(kit, d - 0.12, floor + 0.2, d + 0.12, floor + 0.36, 0.03)
            kit.use("steel", (0.4, 0.42, 0.42))
            for q in (-4.0, 2.5):
                kit.box((q - 1.1, roof + 0.3, -0.6), (q + 1.1, roof + 0.56, 0.6), 0.0, 0)
            kit.use("iron", (0.5, 0.5, 0.5))
            for q in (a + 2.6, c - 2.6):
                kit.box((q - 1.5, 0.2, -1.1), (q + 1.5, low + 0.05, 1.1), 0.0, 0)
            if n == 1:
                kit.use("steel", (0.36, 0.3, 0.3))
                for s in (-1, 1):
                    kit.tube([(-0.7, roof + 0.4, s * 0.5), (0.3, 4.15, s * 0.4), (-0.3, 4.86, s * 0.4)], 0.03, 4)
                kit.tube([(-0.3, 4.87, -0.7), (-0.3, 4.87, 0.7)], 0.03, 4)


def railings(kit, x0, x1, high=1.9, gate=None):
    """A fence of steel bars with points, its line at z 0."""
    kit.density = 0.0
    paint = (0.4, 0.46, 0.44)
    kit.use("steel", paint)
    count = round((x1 - x0) / 0.15)
    for i in range(count + 1):
        x = x0 + (x1 - x0) * i / count
        if gate and gate[0] < x < gate[1]:
            continue
        for s in (1, -1):
            ring = [(x - 0.022, 0.08, 0.0), (x + 0.022, 0.08, 0.0), (x + 0.022, high - 0.06, 0.0), (x, high, 0.0),
                    (x - 0.022, high - 0.06, 0.0)]
            kit.add(ring, [[0, 1, 2, 3, 4][::s]], [(0, 0), (0.04, 0), (0.04, 1.8), (0.02, 1.9), (0, 1.8)][::s])
    for y in (0.3, high - 0.32):
        for a, c in (((x0, x1),) if not gate else ((x0, gate[0]), (gate[1], x1))):
            kit.box((a, y, -0.03), (c, y + 0.05, 0.0), 0.0, 0)
    posts = [x0 + (x1 - x0) * i / max(1, round((x1 - x0) / 2.5)) for i in range(max(1, round((x1 - x0) / 2.5)) + 1)]
    for x in posts + (list(gate) if gate else []):
        if not gate or not gate[0] < x < gate[1]:
            kit.box((x - 0.04, 0.0, -0.05), (x + 0.04, high + 0.04, 0.03), 0.0, 1)


def steps(kit, wide, count, tread=0.32, rise=0.17):
    """Steps of concrete up a bank; they climb towards negative z."""
    with kit.light(5.0):
        for i in range(count):
            kit.use("concrete", bridge.CONCRETE).shade(0.05)
            kit.box((-wide / 2, -0.1, -(i + 1) * tread - 0.02), (wide / 2, (i + 1) * rise, -i * tread), 0.0, 0)
    with kit.light(0.0):
        kit.use("steel", (0.5, 0.52, 0.52))
        for s in (-1, 1):
            x = s * (wide / 2 + 0.06)
            kit.tube([(x, 0.0, 0.0), (x, 0.95, 0.0), (x, count * rise + 0.95, -count * tread),
                      (x, count * rise, -count * tread)], 0.022, 6)


def street_lamp(kit, high=5.6):
    """A mast of steel whose arm reaches over positive z."""
    kit.density = 0.0
    kit.use("steel", (0.48, 0.5, 0.5))
    kit.turned([(0.09, -0.05), (0.09, 0.9), (0.06, 1.0), (0.045, high)], 8)
    kit.tube([(0.0, high - 0.02, 0.0), (0.0, high + 0.14, 0.3), (0.0, high + 0.16, 0.9)], 0.03, 6)
    kit.use("steel", (0.36, 0.38, 0.38))
    kit.box((-0.13, high + 0.1, 0.78), (0.13, high + 0.24, 1.42), 0.02, 2)
    kit.use("plain", (1.0, 0.8, 0.52), "lamp")
    kit.box((-0.1, high + 0.07, 0.84), (0.1, high + 0.1, 1.36), 0.0)
