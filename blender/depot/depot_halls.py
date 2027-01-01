# SPDX-License-Identifier: GPL-2.0-or-later
"""The buildings of the tram depot: the car shed with its four gables and
eight arched gates, the workshop under a saw-tooth roof, the offices. Each
faces positive z. Imported by depot_all.py."""
import math

import numpy as np

import backs
import buildings as b
import depot_cars as cars
import depot_plan as p
import homes

WALL = ((1.0, 1.0, 1.0), "wall")
OTHER = ((1.0, 1.0, 1.0), "wall_2")
TRIM = (0.84, 0.81, 0.74)
GREEN = (0.5, 0.6, 0.53)
IRON = (0.3, 0.33, 0.33)
PALE = (0.8, 0.77, 0.7)


# --- parts ------------------------------------------------------------------------------------

def _bow(half, spring, rise, steps=12):
    """A flat arch over an opening: its points from left to right, and the
    way each looks outwards."""
    radius = (half * half + rise * rise) / (2.0 * rise)
    middle = spring + rise - radius
    reach = math.asin(half / radius)
    turns = np.linspace(-reach, reach, steps + 1)
    points = [(radius * math.sin(a), middle + radius * math.cos(a)) for a in turns]
    return points, [(math.sin(a), math.cos(a)) for a in turns]


def arched(walls, x0, x1, y1, gates, holes=(), gable=0.0, deep=0.42, paint=WALL, half=p.GATE, spring=p.SPRING,
           rise=p.RISE):
    """A wall with arched gates at the places `gates` along x, and other
    openings."""
    top = spring + rise
    b.wall(walls, x0, x1, 0.0, y1, [*[(x - half, 0.0, x + half, top) for x in gates], *holes], deep=deep,
           paint=paint[0], by=paint[1], gable=gable)
    bow, out = _bow(half, spring, rise)
    for x in gates:
        walls.use("brick", *paint)
        points, faces, uv, light = [], [], [], []
        for (ax, ay), (cx, cy) in zip(bow, bow[1:]):
            ring = [(ax, ay), (cx, cy), (cx, top), (ax, top)]
            if abs(ay - top) < 1e-4:
                ring.pop(3)
            elif abs(cy - top) < 1e-4:
                ring.pop(2)
            faces.append(list(range(len(points), len(points) + len(ring))))
            points += [(x + u, v, 0.0) for u, v in ring]
            uv += [(x + u, v) for u, v in ring]
            light += [(u + half, v - spring) for u, v in ring]
        walls.add(points, faces, uv, light, [0] * len(faces), [(2 * half, rise)])
        # The underside of the arch.
        walls.surface([[(x + u, v, 0.0) for u, v in bow], [(x + u, v, -deep) for u, v in bow]], flip=True)
        # A ring of bricks on end around it, a little proud of the wall.
        walls.use("brick", tuple(c * 0.86 for c in paint[0]), paint[1])
        wide, proud = 0.36, 0.045
        points, faces, uv, light, long = [], [], [], [], 0.0
        for i in range(len(bow) - 1):
            step = math.hypot(bow[i + 1][0] - bow[i][0], bow[i + 1][1] - bow[i][1])
            a, c = bow[i], bow[i + 1]
            d = (c[0] + out[i + 1][0] * wide, c[1] + out[i + 1][1] * wide)
            e = (a[0] + out[i][0] * wide, a[1] + out[i][1] * wide)
            base = len(points)
            points += [(x + q[0], q[1], proud) for q in (a, c, d, e)]
            faces.append([base, base + 1, base + 2, base + 3])
            uv += [(0.0, long), (0.0, long + step), (wide, long + step), (wide, long)]
            light += [(long, 0.0), (long + step, 0.0), (long + step, wide), (long, wide)]
            base = len(points)
            points += [(x + d[0], d[1], proud), (x + d[0], d[1], 0.0), (x + e[0], e[1], 0.0), (x + e[0], e[1], proud)]
            faces.append([base, base + 1, base + 2, base + 3])
            uv += [(0.0, long + step), (proud, long + step), (proud, long), (0.0, long)]
            light += [(long + step, wide), (long + step, wide), (long, wide), (long, wide)]
            long += step
        walls.add(points, faces, uv, light, [0] * len(faces), [(long, wide)])


def dusty(kit, x0, y0, x1, y1, z, low=0.45):
    """Glass that the light behind it makes glow a little."""
    kit.use("plain", (kit.between(0.1, 0.9), kit.between(low, 0.92), kit.between(0.3, 1.0)), "lit")
    homes._flat(kit, x0, y0, x1, y1, z)


def on_end(walls, x0, x1, y, paint=WALL, high=0.34, proud=0.035):
    """Bricks on end over an opening."""
    with walls.light(8.0):
        walls.use("brick", tuple(c * 0.86 for c in paint[0]), paint[1])
        points = [(x0, y, proud), (x1, y, proud), (x1, y + high, proud), (x0, y + high, proud),
                  (x1, y + high, 0.0), (x0, y + high, 0.0), (x0, y, -0.02), (x1, y, -0.02)]
        faces = [[0, 1, 2, 3], [3, 2, 4, 5], [6, 7, 1, 0]]
        uv = [(0.0, x0), (0.0, x1), (high, x1), (high, x0), (0.0, x0), (0.0, x1), (proud, x1), (proud, x0),
              (0.0, x0), (0.0, x1), (proud, x1), (proud, x0)]
        light = [(0.0, 0.0), (x1 - x0, 0.0), (x1 - x0, high), (0.0, high), (0.0, high), (x1 - x0, high),
                 (x1 - x0, high), (0.0, high), (0.0, 0.0), (x1 - x0, 0.0), (x1 - x0, 0.0), (0.0, 0.0)]
        walls.add(points, faces, uv, light, [0, 0, 0], [(x1 - x0, high)])


def ivy(kit, x0, x1, tops, seed=5, dense=9.0):
    """Ivy on a wall at z 0 between two places along x; `tops` says how high it
    has come, from left to right."""
    rng = np.random.default_rng(seed)
    with kit.light(0.0):
        for _ in range(round((x1 - x0) * sum(tops) / len(tops) * dense)):
            t = rng.random()
            top = float(np.interp(t, np.linspace(0, 1, len(tops)), tops))
            y = top * rng.random() ** 0.8
            r = rng.uniform(0.1, 0.19) * (1.1 - 0.35 * y / top)
            kit.use("moss", (0.66, 0.9, 0.56)).shade(0.28)
            a, lean = rng.uniform(0, 2 * math.pi), rng.uniform(0.02, 0.1)
            x = x0 + (x1 - x0) * t
            # A leaf or three: a flat star that stands a little off the wall.
            ring = [(x + math.cos(a + k * math.pi / 3) * r * (1.0 if k % 2 == 0 else 0.55),
                     y + 0.15 + math.sin(a + k * math.pi / 3) * r * (1.0 if k % 2 == 0 else 0.55),
                     0.03 + lean * (0.4 + 0.6 * ((k * 2 + int(a * 3)) % 3) / 2)) for k in range(6)]
            kit.add([(x, y + 0.15, 0.05 + lean)] + ring, [[0, k + 1, (k + 1) % 6 + 1] for k in range(6)],
                    [q for k in range(6) for q in ((0.0, 0.0), (0.1, 0.1 * k), (0.1, 0.1 * k + 0.1))])


def _leaves(kit, x, half, spring, rise, z, tone, by="own"):
    """A closed gate before a hall: four leaves, glazed above, that follow the
    arch."""
    bow, _ = _bow(half, spring, rise, 24)
    bx, by_ = [q[0] for q in bow], [q[1] for q in bow]
    edge = np.linspace(-half, half, 5)
    low = 1.75
    with kit.light(0.0):
        b.dark(kit, x - half, 0.0, x + half, low + 0.1, z - 0.05)
        for i in range(4):
            a, c = edge[i] + 0.012, edge[i + 1] - 0.012
            high = min(float(np.interp(a, bx, by_)), float(np.interp(c, bx, by_)))
            # Upright boards below, a cross bar, then panes.
            count = 6
            for k in range(count):
                u, v = a + (c - a) * k / count, a + (c - a) * (k + 1) / count
                kit.use("timber", tone, by).shade(0.07)
                kit.box((x + u + 0.003, 0.05, z - 0.04), (x + v - 0.003, low, z), 0.0, 1)
            kit.use("timber", tuple(t * 0.92 for t in tone), by)
            for u, v in ((a, a + 0.1), (c - 0.1, c)):
                top = float(np.interp((u + v) / 2, bx, by_)) + 0.05
                kit.box((x + u, 0.05, z - 0.03), (x + v, top, z + 0.035), 0.0, 1)
            for y in (0.12, low - 0.06, high - 0.1):
                kit.box((x + a + 0.1, y, z - 0.03), (x + c - 0.1, y + 0.13, z + 0.03), 0.0, 0)
            steps = 4
            for k in range(steps):
                # Most panes let one look in; some are blind with dust.
                for u, v in ((a + 0.1, (a + c) / 2), ((a + c) / 2, c - 0.1)):
                    if kit.rng.random() < 0.3:
                        y = low + 0.07 + (high - 0.17 - low) * k / steps
                        dusty(kit, x + u, y, x + v, y + (high - 0.17 - low) / steps, z - 0.02)
            kit.use("timber", tuple(t * 0.92 for t in tone), by)
            kit.box((x + (a + c) / 2 - 0.018, low + 0.07, z - 0.02), (x + (a + c) / 2 + 0.018, high - 0.1, z + 0.012),
                    0.0, 1)
            for k in range(1, steps):
                y = low + 0.07 + (high - 0.17 - low) * k / steps
                kit.box((x + a + 0.1, y - 0.016, z - 0.02), (x + c - 0.1, y + 0.016, z + 0.01), 0.0, 0)
            kit.use("iron")
            s = -1 if i < 2 else 1
            if i in (0, 3):
                for y in (0.35, 1.5, 3.3):
                    kit.box((x + s * half - s * 0.6, y - 0.03, z + 0.035), (x + s * half, y + 0.03, z + 0.05), 0.0, 0)
            else:
                kit.tube([(x + s * 0.1, 1.05, z + 0.04), (x + s * 0.1, 1.07, z + 0.1), (x + s * 0.1, 1.3, z + 0.1),
                          (x + s * 0.1, 1.32, z + 0.04)], 0.013, 5)
        # Filled up to the arch.
        kit.use("timber", tuple(t * 0.85 for t in tone), by)
        kit.surface([[(x + u, min(v, spring + rise) - 0.12, z + 0.02) for u, v in bow],
                     [(x + u, v + 0.02, z + 0.02) for u, v in bow]])


def _folded(kit, x, half, high, tone):
    """The leaves of an open gate, folded against its sides."""
    with kit.light(0.0):
        for s in (-1, 1):
            for k in range(2):
                at = x + s * (half - 0.05 - k * 0.075)
                kit.use("timber", tuple(t * (1.0 - 0.06 * k) for t in tone))
                out = 0.86 - 0.05 * k
                kit.box((at - 0.025, 0.05, -0.1), (at + 0.025, 1.75, out - 0.1), 0.0, 1)
                for z in (-0.1, out - 0.18):
                    kit.box((at - 0.027, 1.75, z), (at + 0.027, high - 0.1, z + 0.08), 0.0, 1)
                kit.box((at - 0.027, high - 0.22, -0.02), (at + 0.027, high - 0.1, out - 0.18), 0.0, 2)
                for y in (2.4, 3.0):
                    kit.box((at - 0.02, y - 0.015, -0.02), (at + 0.02, y + 0.015, out - 0.18), 0.0, 2)


def _number(kit, x, y, number):
    """The number of a track on white enamel."""
    kit.use("plain", (0.2, 0.25, 0.3))
    kit.box((x - 0.24, y - 0.24, 0.0), (x + 0.24, y + 0.24, 0.05), 0.0, 1)
    kit.use("plain", (0.95, 0.94, 0.9))
    homes._flat(kit, x - 0.215, y - 0.215, x + 0.215, y + 0.215, 0.053)
    cars.figures(kit, number, x, y - 0.15, 0.3, 0.056)


def _hall(kit, x0, x1, high, deep, gates, back=True):
    """What one sees through open gates: a hall of white brick with a dado, iron
    posts, beams under the roof, pits between the rails and lamps in rows."""
    with kit.light(5.0):
        kit.use("plaster", (0.82, 0.77, 0.66))
        kit.surface([[(x0, 1.5, 0.0), (x0, 1.5, -deep)], [(x0, high, 0.0), (x0, high, -deep)]])
        kit.surface([[(x1, 1.5, -deep), (x1, 1.5, 0.0)], [(x1, high, -deep), (x1, high, 0.0)]])
        kit.surface([[(x0, 1.5, -deep), (x1, 1.5, -deep)], [(x0, high, -deep), (x1, high, -deep)]])
        kit.use("plaster", (0.56, 0.42, 0.3))
        kit.surface([[(x0, 0.0, 0.0), (x0, 0.0, -deep)], [(x0, 1.5, 0.0), (x0, 1.5, -deep)]])
        kit.surface([[(x1, 0.0, -deep), (x1, 0.0, 0.0)], [(x1, 1.5, -deep), (x1, 1.5, 0.0)]])
        kit.surface([[(x0, 0.0, -deep), (x1, 0.0, -deep)], [(x0, 1.5, -deep), (x1, 1.5, -deep)]])
        kit.use("concrete", (0.58, 0.55, 0.5))
        rows = [[(x, 0.005, -deep * k / 4) for x in np.linspace(x0, x1, 5)] for k in range(5)]
        kit.surface(rows)
        kit.use("timber", (0.62, 0.52, 0.4))
        kit.surface([[(x0, high, -deep), (x1, high, -deep)], [(x0, high, 0.0), (x1, high, 0.0)]])
    with kit.light(0.0):
        count = max(2, round(deep / 3.2))
        for i in range(count):
            z = -0.9 - (deep - 1.6) * i / (count - 1)
            kit.use("steel", (0.46, 0.44, 0.38))
            kit.box((x0, high - 0.5, z - 0.07), (x1, high - 0.28, z + 0.07), 0.0, 0)
            kit.box(((x0 + x1) / 2 - 0.09, 0.0, z - 0.09), ((x0 + x1) / 2 + 0.09, high - 0.3, z + 0.09), 0.0, 1)
        for x in gates:
            # The pit and the rails at its edges.
            kit.use("plain", (0.06, 0.055, 0.05))
            kit.add([(x - 0.42, 0.012, -2.0), (x + 0.42, 0.012, -2.0), (x + 0.42, 0.012, -deep + 1.5),
                     (x - 0.42, 0.012, -deep + 1.5)], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 9), (0, 9)])
            kit.use("iron", (1.0, 0.97, 0.93))
            for s in (-1, 1):
                kit.box((x + s * 0.585 - 0.035, 0.0, -deep + 1.0), (x + s * 0.585 + 0.035, 0.022, 0.4), 0.0, 2)
            for k in range(3):
                z = -2.2 - k * (deep - 4.0) / 2.4
                kit.use("iron", (0.6, 0.62, 0.6))
                kit.tube([(x + 1.2, high - 0.3, z), (x + 1.2, high - 0.72, z)], 0.014, 4, caps=False)
                with kit.at(x + 1.2, high - 0.9, z):
                    kit.use("steel", (0.24, 0.36, 0.33))
                    kit.turned([(0.3, 0.0), (0.28, 0.03), (0.1, 0.13), (0.04, 0.2), (0.0, 0.2)], 10)
                    kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
                    kit.turned([(0.0, -0.06), (0.09, -0.02), (0.1, 0.03)], 8)
        if back:
            # Tall windows in the wall at the end, a bench and lockers.
            for x in gates:
                kit.use("plain", (0.5, 0.0, 0.0), "glass")
                homes._flat(kit, x - 1.05, 2.0, x + 1.05, 3.9, -deep + 0.04)
                kit.use("plain", IRON)
                for k in range(5):
                    kit.box((x - 1.07 + k * 0.525, 2.0, -deep + 0.04), (x - 1.03 + k * 0.525, 3.9, -deep + 0.07),
                            0.0, 1)
                for k in range(4):
                    kit.box((x - 1.07, 1.98 + k * 0.633, -deep + 0.04), (x + 1.07, 2.02 + k * 0.633, -deep + 0.07),
                            0.0, 0)
            kit.use("timber", (0.6, 0.48, 0.35))
            kit.box((x0 + 0.1, 0.8, -deep + 0.1), (x0 + 0.75, 0.88, -4.0), 0.0, 2)
            for i in range(6):
                kit.use("steel", (0.6, 0.56, 0.44)).shade(0.1)
                kit.box((x1 - 0.5, 0.0, -3.4 - i * 0.55), (x1 - 0.02, 1.85, -2.9 - i * 0.55), 0.0, 1)


def _oculus(kit, x, y, radius, clock=False):
    """A round window in a ring of stone; or a clock in its place."""
    with kit.at(x, y, 0.0, tilt=90), kit.light(0.0):
        kit.use("concrete", TRIM)
        kit.turned([(radius + 0.2, -0.02), (radius + 0.2, 0.07), (radius + 0.14, 0.1), (radius, 0.1),
                    (radius, -0.02)], 28)
        if clock:
            kit.use("plain", (0.95, 0.94, 0.89))
            kit.disc(radius, 0.05, 28)
        else:
            kit.use("plain", (0.35, 0.62, 0.5), "lit")
            kit.disc(radius, 0.02, 28)
    with kit.at(x, y, 0.0), kit.light(0.0):
        if clock:
            kit.use("plain", (0.12, 0.13, 0.14))
            for i in range(12):
                with kit.at(roll=i * 30.0):
                    long = 0.2 if i % 3 == 0 else 0.11
                    kit.box((-0.022, radius - long - 0.05, 0.05), (0.022, radius - 0.05, 0.062), 0.0, 1)
            # Twenty minutes past seven.
            for turn, long, wide in ((-220.0, 0.52, 0.05), (-120.0, 0.8, 0.036)):
                with kit.at(roll=turn):
                    kit.box((-wide / 2, -0.12, 0.064), (wide / 2, radius * long, 0.078), 0.0, 1)
            return
        kit.use("plain", (0.24, 0.27, 0.27))
        for turn in (0, 45, 90, 135):
            with kit.at(roll=turn):
                for s in (-1, 1):
                    kit.box((-0.02, s * 0.28 if s > 0 else -radius, 0.02), (0.02, radius if s > 0 else -0.28, 0.055),
                            0.0, 1)
        ring = [(math.cos(a) * 0.28, math.sin(a) * 0.28, 0.035) for a in np.linspace(0, 2 * math.pi, 17)[:-1]]
        kit.tube(ring, 0.022, 4, closed=True)


def _coping(walls, kit, half, eave, rise, paint):
    """What crowns a gable: steps of brick under slabs of stone, a shoulder at
    each end and a ball on the top."""
    with walls.light(0.0):
        count = 15
        for i in range(count):
            for s in (-1, 1):
                t = (i + 0.5) / count
                x, y = s * half * (1 - t), eave + rise * t
                walls.use("brick", tuple(c * 0.92 for c in paint[0]), paint[1])
                walls.box((x - half / count * 0.5, y - 0.56, -0.02), (x + half / count * 0.5, y - 0.2, 0.08), 0.0, 0)
    with kit.light(0.0):
        kit.use("concrete", TRIM)
        parts = 5
        for s in (-1, 1):
            for i in range(parts):
                a, c = i / parts + 0.003, (i + 1) / parts - 0.003
                kit.use("concrete", TRIM).shade(0.07)
                kit.beam((s * half * (1 - a) * 1.01, eave + rise * a + 0.03, -0.1),
                         (s * half * (1 - c) * 1.01, eave + rise * c + 0.03, -0.1), 0.62, 0.15, 0.015)
        kit.use("concrete", TRIM)
        kit.box((-0.34, eave + rise - 0.1, -0.42), (0.34, eave + rise + 0.34, 0.24), 0.02, 0)
        with kit.at(0.0, eave + rise + 0.34, -0.1):
            kit.turned([(0.24, 0.0), (0.16, 0.06), (0.1, 0.12), (0.2, 0.24), (0.24, 0.36), (0.2, 0.48), (0.08, 0.57),
                        (0.0, 0.58)], 12)


# --- the car shed -------------------------------------------------------------------------------

def shed(walls, kit):
    """Four gables side by side. Behind open gates lie halls with their lamps
    on."""
    half, rise = p.BAY / 2, p.PEAK - p.EAVE
    for i in range(p.BAYS):
        mine = p.GATES[2 * i:2 * i + 2]
        x = p.SHED + p.BAY * (i + 0.5)
        with b.both(walls, kit, x, 0.0, p.FRONT):
            gates = (-p.APART, p.APART)
            with walls.light(10.0):
                arched(walls, -half, half, p.EAVE, gates, gable=rise)
            _dressing(walls, kit, half, gates, i)
            _coping(walls, kit, half, p.EAVE, rise, WALL)
            _oculus(kit, 0.0, 6.35, 0.72 if i == 2 else 0.66, clock=i == 2)
            deep = 15.0
            if any(one != "closed" for one in mine):
                _hall(kit, -half + 0.35, half - 0.35, 4.75, deep, gates)
            for k, x_gate in enumerate(gates):
                if mine[k] == "closed":
                    _leaves(kit, x_gate, p.GATE, p.SPRING, p.RISE, -0.34, GREEN)
                else:
                    _folded(kit, x_gate, p.GATE, p.SPRING, GREEN)
                _number(kit, x_gate, p.SPRING + p.RISE + 0.72, 2 * i + k + 1)
            _bay_roof(walls, kit, half, i)
    # The long walls at both sides.
    with walls.light(2.0):
        deep = p.FRONT - p.BACK
        for x, turn in ((p.SHED, -90), (-p.SHED, 90)):
            with b.both(walls, kit, x, 0.0, (p.FRONT + p.BACK) / 2, turn=turn):
                holes = [(-deep / 2 + 3.0 + 4.4 * k, 1.8, -deep / 2 + 5.0 + 4.4 * k, 4.2) for k in range(6)]
                b.wall(walls, -deep / 2, deep / 2, 0.0, p.EAVE, holes, by="wall", deep=0.2)
                for h in holes:
                    b.window(kit, (h[0] + h[2]) / 2, 1.8, 2.0, 2.4, across=4, up=4, paint=IRON, thin=0.03, plain=True)
                walls.use("brick", *WALL)
                for k in range(8):
                    at = -deep / 2 + 1.6 + 4.4 * k - 0.8
                    if at < deep / 2:
                        walls.box((at - 0.3, 0.0, -0.02), (at + 0.3, p.EAVE - 0.3, 0.14), 0.0, 0)


def _dressing(walls, kit, half, gates, number):
    """Pillars, plinth, cornices and lamps of one gable."""
    # The piers carry light of their own: a lamp hangs close before them.
    with walls.light(9.0):
        walls.use("brick", tuple(c * 0.95 for c in WALL[0]), WALL[1])
        for x, wide in ((-half, 0.42), (half, 0.42)):
            walls.box((x - wide, 0.5, -0.05), (x + wide, p.EAVE + 0.35, 0.16), 0.0, 0)
        walls.box((-0.36, 0.5, -0.05), (0.36, p.SPRING + p.RISE + 0.5, 0.1), 0.0, 0)
    with walls.light(0.0):
        # Two lines of bricks, the upper one on teeth.
        y = p.SPRING + p.RISE + 0.52
        walls.box((-half + 0.42, y + 0.62, -0.05), (half - 0.42, y + 0.77, 0.12), 0.0, 0)
        count = 34
        for i in range(count):
            x = -half + 0.5 + (2 * half - 1.0) * (i + 0.5) / count
            walls.box((x - 0.075, y + 0.46, -0.02), (x + 0.075, y + 0.62, 0.09), 0.0, 1)
    with kit.light(0.0):
        kit.use("concrete", TRIM)
        for x, wide in ((-half, 0.5), (half, 0.5)):
            kit.box((x - wide, p.EAVE + 0.35, -0.2), (x + wide, p.EAVE + 0.52, 0.26), 0.02, 0)
        kit.use("concrete", (0.66, 0.64, 0.6))
        edges = [-half, gates[0] - p.GATE, gates[0] + p.GATE, gates[1] - p.GATE, gates[1] + p.GATE, half]
        for a, c in zip(edges[::2], edges[1::2]):
            kit.box((a, 0.0, -0.1), (c, 0.5, 0.2 if c - a < 0.8 else 0.07), 0.02, 0)
        # Stones at the corners of the gates that wheels may hit, and where
        # the arches spring.
        for x in gates:
            for s in (-1, 1):
                kit.use("concrete", TRIM)
                kit.box((x + s * p.GATE, p.SPRING - 0.3, -0.3), (x + s * (p.GATE + 0.46), p.SPRING - 0.02, 0.07),
                        0.015, 0)
                kit.use("iron", (0.7, 0.66, 0.6))
                with kit.at(x + s * (p.GATE + 0.12), 0.0, 0.16):
                    kit.turned([(0.16, 0.0), (0.14, 0.3), (0.09, 0.5), (0.0, 0.56)], 9)
            kit.use("concrete", TRIM)
            kit.solid([(x - 0.13, p.SPRING + p.RISE - 0.04, 0.09), (x + 0.13, p.SPRING + p.RISE - 0.04, 0.09),
                       (x + 0.21, p.SPRING + p.RISE + 0.42, 0.09), (x - 0.21, p.SPRING + p.RISE + 0.42, 0.09),
                       (x - 0.13, p.SPRING + p.RISE - 0.04, -0.1), (x + 0.13, p.SPRING + p.RISE - 0.04, -0.1),
                       (x + 0.21, p.SPRING + p.RISE + 0.42, -0.1), (x - 0.21, p.SPRING + p.RISE + 0.42, -0.1)],
                      [[0, 1, 2, 3], [7, 6, 5, 4], [1, 0, 4, 5], [2, 1, 5, 6], [3, 2, 6, 7], [0, 3, 7, 4]], 0.015)
        # Water comes down between the gables.
        if number:
            kit.use("steel", (0.36, 0.39, 0.38))
            kit.box((-half - 0.2, p.EAVE - 0.35, 0.16), (-half + 0.2, p.EAVE - 0.02, 0.42), 0.02, 1)
            kit.tube([(-half, p.EAVE - 0.3, 0.28), (-half, 0.25, 0.28), (-half, 0.1, 0.45)], 0.06, 7)
            for y in (1.2, 3.0, 4.3):
                kit.box((-half - 0.09, y, 0.15), (-half + 0.09, y + 0.04, 0.36), 0.0, 0)
    with kit.at(0.0, p.SPRING - 0.55, 0.1), kit.light(0.0):
        b.wall_lamp(kit)


def _bay_roof(walls, kit, half, number):
    """Slates on both sides, and along the ridge a long lantern of glass."""
    peak = p.PEAK - 0.35
    eave = p.EAVE - 0.1
    b.roof(kit, half, eave, peak, -0.3, p.BACK - p.FRONT, over=0.0, density=1.2)
    with kit.light(0.0):
        z0, z1 = -4.0, p.BACK - p.FRONT + 4.0
        for s in (-1, 1):
            kit.use("plain", IRON)
            kit.surface([[(s * 1.5, peak - 0.9, z0), (s * 1.5, peak - 0.9, z1)],
                         [(s * 1.5, peak + 0.5, z0), (s * 1.5, peak + 0.5, z1)]], flip=s < 0)
            for k in range(6):
                a = z0 + (z1 - z0) * k / 6
                c = z0 + (z1 - z0) * (k + 1) / 6
                with kit.at(s * 1.51, 0.0, (a + c) / 2, turn=90 * s):
                    b.pane(kit, (c - a) / 2 + 0.08, peak - 0.35, (a - c) / 2 - 0.08, peak + 0.4, 0.0)
            kit.use("plain", (0.5, 0.0, 0.2), "glass")
            kit.surface([[(s * 1.75, peak + 0.45, z0 - 0.1), (s * 1.75, peak + 0.45, z1)],
                         [(0.0, peak + 1.1, z0 - 0.1), (0.0, peak + 1.1, z1)]], flip=s < 0)
        kit.use("plain", (0.8, 0.77, 0.7))
        kit.add([(-1.5, peak - 0.9, z0), (1.5, peak - 0.9, z0), (1.5, peak + 0.5, z0), (0.0, peak + 1.1, z0),
                 (-1.5, peak + 0.5, z0)], [[0, 1, 2, 3, 4]], [(0, 0), (3, 0), (3, 1.4), (1.5, 2), (0, 1.4)])
    with walls.at(0.0, 0.0, p.BACK - p.FRONT, turn=180), walls.light(0.6):
        b.wall(walls, -half, half, 0.0, eave, gable=peak - eave, by="wall")


# --- the workshop -------------------------------------------------------------------------------

def workshop(walls, kit):
    """Three bays whose roofs stand up like the teeth of a saw: glass towards
    the left, slates towards the right. One sees a car on jacks inside."""
    x0, x1 = p.WORKSHOP
    step = (x1 - x0) / 3
    low, high = 5.0, 7.5
    wide, tall = 2.15, 4.3
    middles = [x0 + step * (i + 0.5) for i in range(3)]
    with b.both(walls, kit, 0.0, 0.0, p.FRONT):
        holes = [(middles[1] - wide, 0.0, middles[1] + wide, tall),
                 (middles[0] - 2.3, 1.1, middles[0] + 2.3, 4.1),
                 (middles[2] - 2.35, 1.1, middles[2] + 0.35, 4.1), (middles[2] + 1.05, 0.06, middles[2] + 2.05, 2.5)]
        with walls.light(9.0):
            b.wall(walls, x0, x1, 0.0, low, holes, by="wall_2", deep=0.3)
            for i in range(3):
                a, c = x0 + step * i, x0 + step * (i + 1)
                walls.use("brick", *OTHER)
                ring = [(a, low), (c, low), (c, low + 0.25), (a + 0.3, high), (a, high)]
                walls.add([(x, y, 0.0) for x, y in ring], [[0, 1, 2, 3, 4]], ring, [(x - a, y - low) for x, y in ring],
                          [0], [(step, high - low)])
        with walls.light(0.0):
            walls.use("brick", tuple(q * 0.94 for q in OTHER[0]), OTHER[1])
            for x in (x0, x0 + step, x0 + 2 * step, x1):
                with walls.light(9.0):
                    walls.box((x - 0.32, 0.45, -0.05), (x + 0.32, low - 0.1, 0.15), 0.0, 0)
            walls.box((x0, low - 0.1, -0.05), (x1, low + 0.06, 0.13), 0.0, 0)
            # Flat arches of bricks on end over the windows.
            for a, _, c, top in holes[1:]:
                on_end(walls, a - 0.2, c + 0.2, top, OTHER)
        with kit.light(0.0):
            _saw(walls, kit, x0, step, low, high)
            kit.use("concrete", (0.66, 0.64, 0.6))
            for a, c in ((x0, middles[1] - wide), (middles[1] + wide, middles[2] + 1.05), (middles[2] + 2.05, x1)):
                kit.box((a, 0.0, -0.1), (c, 0.45, 0.07), 0.015, 0)
            # The gate: a steel beam, a door that slides, open.
            kit.use("steel", IRON)
            kit.box((middles[1] - wide - 0.35, tall, -0.2), (middles[1] + wide + 0.35, tall + 0.34, 0.05), 0.012, 0)
            kit.box((middles[1] - wide - 0.2, tall + 0.02, 0.07), (middles[1] + wide * 3 + 0.2, tall + 0.14, 0.14),
                    0.0, 0)
            at = middles[1] + wide * 2 + 0.15
            for k in range(8):
                kit.use("timber", GREEN).shade(0.07)
                kit.box((at - wide + k * wide / 4 + 0.004, 0.12, 0.09),
                        (at - wide + (k + 1) * wide / 4 - 0.004, tall, 0.15),
                        0.0, 1)
            kit.use("timber", tuple(t * 0.9 for t in GREEN))
            for y in (0.3, 2.1, tall - 0.3):
                kit.box((at - wide + 0.05, y - 0.09, 0.15), (at + wide - 0.05, y + 0.09, 0.19), 0.0, 0)
            kit.beam((at - wide + 0.15, 0.4, 0.17), (at + wide - 0.15, 2.0, 0.17), 0.035, 0.15, 0.0)
            kit.beam((at - wide + 0.15, tall - 0.4, 0.17), (at + wide - 0.15, 2.2, 0.17), 0.035, 0.15, 0.0)
        a, _, c, top = holes[1]
        b.window(kit, (a + c) / 2, 1.1, c - a, top - 1.1, z=-0.24, across=8, up=6, paint=IRON, thin=0.035, sharp=True)
        a, _, c, top = holes[2]
        # The wall slides over this one; it stays free of the door.
        b.window(kit, (a + c) / 2, 1.1, c - a, top - 1.1, z=-0.24, across=5, up=6, paint=IRON, thin=0.035, sharp=True)
        a, y, c, top = holes[3]
        with kit.light(0.0):
            kit.use("timber", GREEN)
            kit.box((a, y, -0.24), (c, 2.0, -0.18), 0.0, 1)
            b.pane(kit, a + 0.06, 2.05, c - 0.06, top - 0.05, -0.2)
            b.pane(kit, a + 0.2, 1.1, c - 0.2, 1.85, -0.175)
            kit.use("concrete", TRIM)
            kit.box((a - 0.15, 0.0, -0.2), (c + 0.15, 0.08, 0.4), 0.015, 0)
        with kit.at(middles[1], 0.0, 0.0):
            _hall(kit, -3.2, 3.2, 4.9, 16.0, (0.0,))
        for x in (middles[1] - wide - 0.75, middles[2] + 1.55):
            with kit.at(x, 3.55 if x < middles[1] else 2.95, 0.05), kit.light(0.0):
                b.wall_lamp(kit)
    with walls.light(1.5):
        deep = 24.0
        for x, turn in ((x0, -90), (x1, 90)):
            with walls.at(x, 0.0, p.FRONT - deep / 2, turn=turn):
                b.wall(walls, -deep / 2, deep / 2, 0.0, low + (2.5 if turn < 0 else 0.25), by="wall_2")
        with walls.at(0.0, 0.0, p.FRONT - deep, turn=180):
            b.wall(walls, -x1, -x0, 0.0, low + 0.2, by="wall_2")


def _saw(walls, kit, x0, step, low, high):
    """The teeth: upright glass on the left of each, a slope to its right."""
    deep = 24.0
    for i in range(3):
        a, c = x0 + step * i, x0 + step * (i + 1)
        with kit.light(1.5):
            kit.use("slates", b.SLATE)
            kit.surface([[(c, low + 0.25, 0.0), (c, low + 0.25, -deep)],
                         [(a + 0.3, high, 0.0), (a + 0.3, high, -deep)]])
        for k in range(8):
            z = -deep * (k + 0.5) / 8
            with kit.at(a - 0.0, 0.0, z, turn=-90):
                b.pane(kit, -1.4, low + 0.4, 1.4, high - 0.15, 0.0)
        kit.use("plain", IRON)
        kit.box((a - 0.03, high - 0.12, -deep), (a + 0.35, high, 0.0), 0.0, 2)
        for k in range(9):
            kit.box((a - 0.03, low + 0.3, -deep * k / 8 - 0.06), (a + 0.05, high - 0.1, -deep * k / 8 + 0.06), 0.0, 1)
        # Stone along the edge one sees.
        kit.use("concrete", TRIM)
        kit.beam((a + 0.26, high + 0.05, -0.06), (c + 0.02, low + 0.31, -0.06), 0.42, 0.13, 0.012)
        kit.box((a - 0.1, high - 0.02, -0.28), (a + 0.38, high + 0.13, 0.16), 0.012, 0)
        kit.use("steel", (0.5, 0.52, 0.52))
        with kit.at(a + step * 0.55, (low + high) / 2 + 0.3, -6.0):
            kit.turned([(0.2, -0.6), (0.2, 0.7), (0.34, 0.75), (0.3, 1.0), (0.0, 1.1)], 10)


# --- the offices --------------------------------------------------------------------------------

def office(walls, kit):
    """Two storeys of brick with bands of stone; below is the canteen, whose
    windows are wide. A turret with a clock looks along the lane."""
    x0, x1 = p.OFFICE
    wide = x1 - x0
    eave = 6.4
    bays = 6
    bay = wide / bays
    with b.both(walls, kit, (x0 + x1) / 2, 0.0, p.FRONT):
        holes, panes = [], []
        for i in range(bays):
            x = -wide / 2 + (i + 0.5) * bay
            if i == 1:
                holes.append((x - 0.75, 0.3, x + 0.75, 3.0))
            else:
                holes.append((x - 1.0, 0.95, x + 1.0, 2.85))
                panes.append((x, 0.95, 2.0, 1.9, 3, 2))
            holes += [(x - 0.95, 4.0, x - 0.1, 5.7), (x + 0.1, 4.0, x + 0.95, 5.7)]
            panes += [(x - 0.525, 4.0, 0.85, 1.7, 2, 3), (x + 0.525, 4.0, 0.85, 1.7, 2, 3)]
        with walls.light(9.0):
            b.wall(walls, -wide / 2, wide / 2, 0.0, eave, holes, by="wall", deep=0.18)
        with walls.light(2.0):
            with walls.at(wide / 2, 0.0, -5.0, turn=90):
                b.wall(walls, -5.0, 5.0, 0.0, eave, by="wall", gable=3.1)
            with walls.at(0.0, 0.0, -10.0, turn=180):
                b.wall(walls, -wide / 2, wide / 2, 0.0, eave, by="wall")
        # The side one sees past the shed: three windows, ivy, a walled-up door.
        with b.both(walls, kit, -wide / 2, 0.0, -5.0, turn=-90):
            side = [(2.6, 4.1, 0.95, 1.6), (-0.3, 4.1, 0.95, 1.6), (2.4, 1.1, 1.1, 1.6)]
            with walls.light(7.0):
                b.wall(walls, -5.0, 5.0, 0.0, eave, [(x - w / 2, y, x + w / 2, y + h) for x, y, w, h in side],
                       by="wall",
                       gable=3.1, deep=0.18)
            for x, y, w, h in side:
                b.window(kit, x, y, w, h, across=2, up=3, sharp=True)
            ivy(kit, -4.9, 0.6, (5.6, 6.3, 5.2, 3.4, 1.2))
        for x, y, w, h, across, up in panes:
            b.window(kit, x, y, w, h, across=across, up=up, sharp=True)
            with kit.light(0.0):
                if y > 3.0 or kit.rng.random() < 0.7:
                    homes.curtains(kit, x, y, w, h, -0.14)
        with walls.light(0.0):
            walls.use("brick", (0.94, 0.94, 0.94), "wall")
            for s in (-1, 1):
                walls.box((s * wide / 2 - 0.3, 0.4, -0.05), (s * wide / 2 + 0.3, eave, 0.1), 0.0, 0)
            count = 52
            for i in range(count):
                x = -wide / 2 + wide * (i + 0.5) / count
                walls.box((x - 0.08, eave - 0.36, -0.02), (x + 0.08, eave - 0.14, 0.12), 0.0, 1)
        with kit.light(0.0):
            kit.use("concrete", TRIM)
            kit.box((-wide / 2 - 0.05, 3.35, -0.05), (wide / 2 + 0.05, 3.55, 0.09), 0.012, 0)
            kit.box((-wide / 2 - 0.1, eave - 0.14, -0.1), (wide / 2 + 0.1, eave + 0.04, 0.24), 0.015, 0)
            kit.use("concrete", (0.66, 0.64, 0.6))
            at = -wide / 2 + 1.5 * bay
            kit.box((-wide / 2, 0.0, -0.1), (at - 0.75, 0.42, 0.06), 0.012, 0)
            kit.box((at + 0.75, 0.0, -0.1), (wide / 2, 0.42, 0.06), 0.012, 0)
            with kit.at(0.0, 0.18, 0.0):
                homes.door(kit, at, (1, 1, 1), "accent", kind=1, high=2.1)
            kit.use("concrete", TRIM)
            for k in range(2):
                kit.box((at - 1.1 - 0.3 * k, 0.0, 0.0), (at + 1.1 + 0.3 * k, 0.3 - 0.15 * k, 0.75 + 0.3 * k), 0.015, 0)
            # A flat roof over the door on two thin posts.
            kit.use("plain", (0.9, 0.88, 0.82))
            kit.box((at - 1.2, 2.95, 0.0), (at + 1.2, 3.07, 1.3), 0.015, 0)
            kit.use("steel", IRON)
            for s in (-1, 1):
                kit.tube([(at + s * 1.05, 0.1, 1.15), (at + s * 1.05, 2.95, 1.15)], 0.03, 7)
            for x in (-wide / 2 + 0.55, wide / 2 - 0.55):
                kit.tube([(x, eave - 0.1, 0.26), (x, eave - 0.4, 0.1), (x, 0.1, 0.1)], 0.05, 6)
            kit.tube([(-wide / 2 - 0.1, eave + 0.08, 0.36), (wide / 2 + 0.1, eave + 0.08, 0.36)], 0.07, 6)
        backs.slope(kit, -wide / 2 - 0.25, wide / 2 + 0.25, eave + 0.05, eave + 3.1, 0.0, -5.0, paint=b.TILE,
                    density=3.0)
        backs.slope(kit, -wide / 2 - 0.25, wide / 2 + 0.25, eave + 0.05, eave + 3.1, -10.0, -5.0, paint=b.TILE,
                    density=0.5)
        for x in (-wide * 0.3, wide * 0.32):
            backs.chimney(walls, kit, x, -5.0, eave + 4.0, 1.3, 4)
        with kit.light(0.0):
            homes.dormer(kit, -bay * 2.0, eave, True, b.TILE)
            homes.dormer(kit, bay * 2.0, eave, True, b.TILE)
            homes.dormer(kit, 0.0, eave, True, b.TILE)
