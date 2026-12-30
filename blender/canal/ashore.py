# SPDX-License-Identifier: GPL-2.0-or-later
"""The banks of the canal and what stands on them: paving, coping, bridges,
lanterns, the tables of a café. Imported by together.py."""
import math

import numpy as np

import buildings as b
import quay
import spots as p

WHITE = (0.93, 0.92, 0.87)


# --- what lies flat -----------------------------------------------------------------------

def _chart(kit, wide, deep, density):
    """Room on the light map for a whole piece of ground of many materials."""
    kit.charts.append((wide, deep, density))
    return len(kit.charts) - 1


def _piece(kit, chart, origin, box, layer, cell=2.0, y=p.GROUND, waves=0.01, turned=False, paint=(1, 1, 1),
           high=None):
    """Part of the ground, lit by its place on `chart`, whose corner with the
    lowest x and the highest z is `origin`."""
    x0, x1, z0, z1 = box
    kit.use(layer, paint)
    nx, nz = max(1, round((x1 - x0) / cell)), max(1, round((z1 - z0) / cell))

    def height(x, z):
        wave = 0.5 * math.sin(x * 0.83 + z * 0.41) + 0.3 * math.sin(x * 0.31 - z * 1.3) \
            + 0.2 * math.sin(x * 1.9 + z * 2.3) - 1.0
        return y + waves * wave + (high(x, z) if high else 0.0)

    points = [(x, height(x, z), z) for z in np.linspace(z1, z0, nz + 1) for x in np.linspace(x0, x1, nx + 1)]
    faces, uv, light = [], [], []
    for i in range(nz):
        for j in range(nx):
            a = i * (nx + 1) + j
            ring = [a, a + 1, a + nx + 2, a + nx + 1]
            faces.append(ring)
            for k in ring:
                x, _, z = points[k]
                uv.append((z, x) if turned else (x, -z))
                light.append((x - origin[0], origin[1] - z))
    kit.density = 1.0
    kit.add(points, faces, uv, light, [chart - len(kit.charts)] * len(faces), [])


def ground(kit):
    """The island with the cage, the streets around it, the other bank and
    the land as far as one can see."""
    inner, end = p.EDGE + 0.5, p.ISLAND
    X, Z = p.CAGE_X - 0.3, p.CAGE_Z - 0.3
    near = p.NEAR_STREET[0]
    # The first chart is the island: tufts of grass look their light up there.
    island = _chart(kit, 2 * end, near - inner, 13.0)
    origin = (-end, near)

    def lay(x0, x1, z0, z1, layer, **more):
        _piece(kit, island, origin, (x0, x1, z0, z1), layer, **more)

    v0, v1 = p.VERGE
    lay(-end, end, inner, v0, "gravel")
    lay(-end, end, v1, -Z, "flags")
    at = -end
    for a, c in (*p.WAYS, (end, end)):
        lay(at, a, v0, v1, "lawn", cell=1.3, high=lambda x, z: 0.035)
        if c > a:
            lay(a, c, v0, v1, "flags")
        at = c
    lay(-end, end, Z, near, "flags")
    lx0, lx1 = p.LAWN_X
    lz0, lz1 = p.LAWN_Z
    for s in (-1, 1):
        def span(u, v):
            return sorted((s * u, s * v))
        lay(*span(X, lx0), -Z, Z, "flags")
        lay(*span(lx1, end), -Z, Z, "flags")
        lay(*span(lx0, lx1), lz0, lz1, "lawn", cell=1.3, high=lambda x, z: 0.035)
        lay(*span(lx0, lx1), -Z, lz0, "flags")
        lay(*span(lx0, lx1), lz1, Z, "flags")
    # The other bank.
    wide = 62.0
    bank = _chart(kit, 2 * wide, p.FAR_EDGE - 0.5 - p.FAR_FRONT, 10.0)
    corner = (-wide, p.FAR_EDGE - 0.5)
    _piece(kit, bank, corner, (-wide, wide, p.FAR_FRONT + 1.9, p.FAR_EDGE - 0.5), "clinker", y=0.0)
    _piece(kit, bank, corner, (-wide, wide, p.FAR_FRONT, p.FAR_FRONT + 1.9), "flags", y=0.05)
    # Streets: two over the canal, one past the near side.
    s0, s1 = p.STREET
    for s in (-1, 1):
        a, c = sorted((s * s0, s * s1))
        road = _chart(kit, c - a, near - p.FAR_FRONT, 7.0)
        _piece(kit, road, (a, near), (a, c, p.FAR_FRONT, near), "setts", cell=1.0, y=-0.1,
               high=lambda x, z: p.rise(z))
        a, c = sorted((s * s1, s * p.SIDE_FRONT))
        walk = _chart(kit, c - a, near - p.EDGE, 6.0)
        _piece(kit, walk, (a, near), (a, c, p.EDGE, near), "flags", y=0.03)
    street = _chart(kit, 180.0, 10.0, 5.0)
    _piece(kit, street, (-90.0, p.NEAR_FRONT + 0.6), (-90.0, 90.0, near, p.NEAR_STREET[1]), "setts", cell=4.0, y=-0.1)
    _piece(kit, street, (-90.0, p.NEAR_FRONT + 0.6), (-90.0, 90.0, p.NEAR_STREET[1] + 0.2, p.NEAR_FRONT + 0.6),
           "flags",
           cell=4.0, y=0.02)
    # Land further away: nobody walks there, one only sees over it.
    for x0, x1, z0, z1 in ((-420, 420, p.NEAR_FRONT + 0.6, 420), (-420, 420, -420, p.FAR_FRONT),
                           (-420, -p.SIDE_FRONT, p.EDGE + 0.5, p.NEAR_FRONT + 0.6),
                           (p.SIDE_FRONT, 420, p.EDGE + 0.5, p.NEAR_FRONT + 0.6),
                           (-420, -wide, p.FAR_FRONT, p.FAR_EDGE - 0.5), (wide, 420, p.FAR_FRONT, p.FAR_EDGE - 0.5),
                           (-420, -p.REACH, p.FAR_EDGE - 0.5, p.EDGE + 0.5), (p.REACH, 420, p.FAR_EDGE - 0.5,
                                                                              p.EDGE + 0.5)):
        far = _chart(kit, x1 - x0, z1 - z0, 0.25)
        _piece(kit, far, (x0, z1), (x0, x1, z0, z1), "asphalt", cell=60.0, y=-0.12)


def _strip(kit, a, c, high=0.05, deep=0.13, long=1.0, edge=0.0):
    """Edging stones from a to c, both (x, z)."""
    a, c = np.asarray(a, dtype=float), np.asarray(c, dtype=float)
    size = np.linalg.norm(c - a)
    count = max(1, round(size / long))
    turn = -math.degrees(math.atan2(c[1] - a[1], c[0] - a[0]))
    for i in range(count):
        m = a + (c - a) * (i + 0.5) / count
        kit.use("concrete", (0.86, 0.84, 0.79)).shade(0.1)
        with kit.at(m[0], 0.0, m[1], turn=turn):
            top = high + kit.between(-0.008, 0.008)
            kit.box((-size / count / 2 + 0.005, -0.2, -deep / 2), (size / count / 2 - 0.005, top, deep / 2), edge, 0)


def edging(kit):
    """The edges of the grass, and the kerbs of the streets."""
    kit.density = 0.0
    v0, v1 = p.VERGE
    at = -p.ISLAND
    for a, c in (*p.WAYS, (p.ISLAND, p.ISLAND)):
        for z in (v0, v1):
            _strip(kit, (at, z), (a, z), edge=0.014 if z == v1 else 0.0)
        for x in (at, a):
            if abs(x) < p.ISLAND:
                _strip(kit, (x, v0), (x, v1))
        at = c
    x0, x1 = p.LAWN_X
    z0, z1 = p.LAWN_Z
    for s in (-1, 1):
        for x in (x0, x1):
            _strip(kit, (s * x, z0), (s * x, z1), long=1.5)
        for z in (z0, z1):
            _strip(kit, (s * x0, z), (s * x1, z))
        _strip(kit, (s * p.STREET[0], -14.4), (s * p.STREET[0], p.NEAR_STREET[0]), 0.0, 0.2, 1.6)
        _strip(kit, (s * p.STREET[1], -14.4), (s * p.STREET[1], p.NEAR_STREET[0]), 0.05, 0.2, 1.6)
    _strip(kit, (-p.ISLAND, p.NEAR_STREET[0]), (p.ISLAND, p.NEAR_STREET[0]), 0.0, 0.2, 2.0)
    _strip(kit, (-90.0, p.NEAR_STREET[1] + 0.1), (90.0, p.NEAR_STREET[1] + 0.1), 0.05, 0.2, 9.0)
    _strip(kit, (-62.0, p.FAR_FRONT + 1.9), (62.0, p.FAR_FRONT + 1.9), 0.06, 0.18, 2.0)


# --- the walls of the canal -----------------------------------------------------------------

def quays(far_walls, near_walls, kit):
    """Both walls down to the water, their coping, weed, rings and ladders."""
    for z, s, walls in ((p.EDGE, 1, near_walls), (p.FAR_EDGE, -1, far_walls)):
        for x0, x1, step, dense in ((-p.REACH, -40.0, 22.0, 0.8), (-40.0, 40.0, 8.0, 6.0),
                                    (40.0, p.REACH, 22.0, 0.8)):
            count = round((x1 - x0) / step)
            for i in range(count):
                a, c = x0 + (x1 - x0) * i / count, x0 + (x1 - x0) * (i + 1) / count
                if s > 0:
                    a, c = c, a
                with walls.light(dense):
                    walls.use("brick", (0.6, 0.42, 0.35)).shade(0.05)
                    walls.surface([[(a, p.WATER - 0.03, z), (c, p.WATER - 0.03, z)], [(a, -0.22, z), (c, -0.22, z)]])
                kit.density = 0.0
                kit.use("moss", (0.85, 0.85, 0.8))
                y = p.WATER + 0.12
                kit.surface([[(a, p.WATER - 0.03, z - s * 0.012), (c, p.WATER - 0.03, z - s * 0.012)],
                             [(a, y + 0.08 * math.sin(a), z - s * 0.01), (c, y + 0.08 * math.sin(c), z - s * 0.01)]])
        x = -40.0
        while x < 39.95:
            long = min(walls.between(0.9, 1.5), 40.0 - x)
            with walls.at(x + long / 2, 0.05 + walls.between(-0.01, 0.01), z + s * 0.23,
                          turn=walls.between(-0.3, 0.3)), walls.light(9.0):
                walls.use("granite", (1.0, 0.98, 0.94)).shade(0.08)
                walls.block((0.0, -0.14, 0.0), (long - 0.012, 0.28, 0.6), 0.025 if s > 0 else 0.0, 0)
            x += long
        for a, c in ((-p.REACH, -40.0), (40.0, p.REACH)):
            with walls.light(0.8):
                walls.use("granite", (1.0, 0.98, 0.94))
                walls.box((a, -0.23, z + s * 0.23 - 0.3), (c, 0.05, z + s * 0.23 + 0.3), 0.0, 0)
    kit.density = 0.0
    for x, z, turn in ((-3.4, p.EDGE, 0), (22.0, p.EDGE, 0), (-24.0, p.FAR_EDGE, 180), (3.0, p.FAR_EDGE, 180),
                       (18.0, p.FAR_EDGE, 180)):
        with kit.at(x, 0.0, z, turn=turn):
            quay.ladder(kit)
    for x in np.arange(-27.0, 28.0, 4.5):
        with kit.at(float(x), -0.42, p.FAR_EDGE + 0.02, tilt=90):
            quay.ring(kit, 0.1)


def road_bridge(walls, kit, x0, x1):
    """A street over the canal on one low arch of brick."""
    a0, a1 = p.EDGE - 1.0, p.FAR_EDGE + 1.0
    middle, half = (a0 + a1) / 2, (a0 - a1) / 2
    zs = np.unique(np.concatenate([np.linspace(-14.6, a0, 7), np.linspace(a0, a1, 19),
                                   np.linspace(a1, p.FAR_FRONT, 7)]))[::-1]

    def under(z):
        t = (z - middle) / half
        return p.WATER - 0.03 + 1.5 * math.sqrt(max(0.0, 1 - t * t)) if abs(t) <= 1.0 else p.WATER - 0.03

    def low(z):
        return under(z) if p.FAR_EDGE < z < p.EDGE else -0.15

    parapet = 0.92
    for x, s in ((x0, -1), (x1, 1)):
        order = zs if s > 0 else zs[::-1]
        out = x + s * 0.32
        with walls.light(8.0 if abs(x) < 34 else 3.0):
            walls.use("brick", b.BRICK[1])
            walls.surface([[(out, low(z), z) for z in order],
                           [(out, p.rise(z) * 0.5 + low(z) * 0.3 + 0.1, z) for z in order],
                           [(out, p.rise(z) + parapet, z) for z in order]])
            walls.surface([[(x, p.rise(z) - 0.15, z) for z in order[::-1]],
                           [(x, p.rise(z) + parapet, z) for z in order[::-1]]])
        with walls.light(5.0):
            for a, c in zip(zs, zs[1:]):
                walls.use("granite", (1.0, 0.98, 0.94)).shade(0.07)
                walls.beam((x + s * 0.16, p.rise(a) + parapet + 0.05, a), (x + s * 0.16, p.rise(c) + parapet + 0.05,
                                                                           c),
                           0.46, 0.13, 0.02)
            # Dressed stones around the arch, and posts at the ends of the wall.
            ring = [z for z in zs if a1 - 0.01 <= z <= a0 + 0.01]
            for a, c in zip(ring, ring[1:]):
                walls.use("granite", (0.96, 0.93, 0.87)).shade(0.1)
                walls.beam((out, under(a) + 0.13, a), (out, under(c) + 0.13, c), 0.12, 0.3, 0.012)
            for z in (-14.6, p.FAR_FRONT + 0.5):
                walls.use("granite", (0.98, 0.95, 0.9))
                walls.block((x + s * 0.16, 0.6, z), (0.62, 1.5, 0.62), 0.03, 1)
                walls.block((x + s * 0.16, 1.42, z), (0.76, 0.16, 0.76), 0.04, 0)
    with walls.light(1.5):
        walls.use("brick", (0.5, 0.33, 0.28))
        ring = [z for z in zs if a1 - 0.01 <= z <= a0 + 0.01]
        walls.surface([[(x0 - 0.3, under(z), z) for z in ring], [(x1 + 0.3, under(z), z) for z in ring]][::-1])


def drawbridge(kit):
    """A white wooden bridge whose middle can be lifted: along z over the
    origin, which lies at the height of the banks in the middle of the canal."""
    reach = (p.EDGE - p.FAR_EDGE) / 2
    top, half = 0.36, 1.25
    kit.density = 8.0

    def deck(z):
        return top + 0.2 * math.cos(z / (reach + 2.0) * math.pi / 2) - 0.2 * max(0.0, abs(z) - reach) / 1.7 * 1.75

    count = 56
    zs = np.linspace(-reach - 1.75, reach + 1.75, count + 1)
    for a, c in zip(zs, zs[1:]):
        tone = kit.between(0.82, 1.0)
        kit.use("timber", (0.7 * tone, 0.6 * tone, 0.49 * tone))
        kit.beam((-half, deck((a + c) / 2), (a + c) / 2), (half, deck((a + c) / 2), (a + c) / 2), c - a - 0.012, 0.07,
                 0.0)
    kit.density = 0.0
    ends = np.linspace(-reach - 1.7, reach + 1.7, 13)
    for s in (-1, 1):
        x = s * (half + 0.07)
        kit.use("plain", WHITE)
        for a, c in zip(ends, ends[1:]):
            kit.beam((x, deck(a) - 0.14, a), (x, deck(c) - 0.14, c), 0.12, 0.3, 0.0)
            kit.beam((x, deck(a) + 1.02, a), (x, deck(c) + 1.02, c), 0.1, 0.075, 0.0)
            kit.beam((x, deck(a) + 0.55, a), (x, deck(c) + 0.55, c), 0.05, 0.06, 0.0)
            kit.beam((x, deck(a) + 0.1, a), (x, deck(c) + 0.98, c), 0.035, 0.05, 0.0)
            kit.beam((x, deck(a) + 0.98, a), (x, deck(c) + 0.1, c), 0.035, 0.05, 0.0)
        for z in ends:
            kit.box((x - 0.05, deck(z) - 0.25, z - 0.05), (x + 0.05, deck(z) + 1.05, z + 0.05), 0.0, 1)
        for z in (-reach - 1.7, reach + 1.7):
            kit.box((x - 0.09, -0.1, z - 0.09), (x + 0.09, 1.2, z + 0.09), 0.015, 1)
            kit.use("plain", (1, 1, 1), "accent")
            with kit.at(x, 1.2, z):
                kit.turned([(0.12, 0.0), (0.12, 0.04), (0.05, 0.07), (0.09, 0.15), (0.0, 0.24)], 9)
            kit.use("plain", WHITE)
    # Piles and beams that carry it.
    for z in (-2.5, 2.5):
        for x in (-half + 0.05, 0.0, half - 0.05):
            kit.use("timber", (0.42, 0.37, 0.31)).shade(0.1)
            kit.tube([(x * 1.12, p.WATER - 0.02, z), (x, deck(z) - 0.3, z)], 0.13, 9)
            kit.use("moss")
            kit.tube([(x * 1.12, p.WATER - 0.02, z), (x * 1.11, p.WATER + 0.16, z)], 0.137, 9, caps=False)
        kit.use("timber", (0.46, 0.41, 0.35))
        kit.box((-half - 0.25, deck(z) - 0.42, z - 0.13), (half + 0.25, deck(z) - 0.2, z + 0.13), 0.015, 0)
        kit.beam((-half, p.WATER + 0.3, z + 0.14), (half, deck(z) - 0.5, z + 0.14), 0.06, 0.12, 0.0)
    # The gate that carries the balance, and the balance itself.
    gate, high = -2.5, 4.15
    kit.density = 7.0
    for s in (-1, 1):
        kit.use("plain", WHITE)
        x = s * (half + 0.26)
        kit.box((x - 0.12, -0.05, gate - 0.13), (x + 0.12, high, gate + 0.13), 0.02, 1)
        kit.beam((x, 2.6, gate), (x - s * 0.75, high - 0.1, gate), 0.1, 0.12, 0.01)
        kit.beam((x, 0.5, gate - 1.35), (x, 2.7, gate), 0.1, 0.12, 0.01)
    kit.use("plain", WHITE)
    kit.box((-half - 0.62, high, gate - 0.15), (half + 0.62, high + 0.28, gate + 0.15), 0.025, 0)
    kit.use("plain", (1, 1, 1), "accent")
    kit.box((-half - 0.7, high + 0.28, gate - 0.22), (half + 0.7, high + 0.35, gate + 0.22), 0.015, 0)
    back, fore, tilt = gate - 2.9, gate + 4.9, 0.055
    at = lambda z: high + 0.52 + (z - gate) * tilt
    for s in (-1, 1):
        x = s * (half - 0.1)
        kit.use("plain", WHITE)
        kit.beam((x, at(back), back), (x, at(fore), fore), 0.17, 0.26, 0.02)
        kit.use("iron")
        with kit.at(x, at(gate) - 0.05, gate, roll=90):
            kit.turned([(0.0, -0.14), (0.09, -0.14), (0.09, 0.14), (0.0, 0.14)], 10)
        z = fore - 0.12
        links = 24
        for i in range(links):
            y0 = deck(z) + 0.05 + (at(fore) - 0.15 - deck(z)) * i / links
            y1 = y0 + (at(fore) - deck(z)) / links * 0.86
            w = 0.022
            if i % 2:
                kit.tube([(x - w, y0, z), (x - w, y1, z), (x + w, y1, z), (x + w, y0, z)], 0.008, 3, closed=True)
            else:
                kit.tube([(x, y0, z - w), (x, y1, z - w), (x, y1, z + w), (x, y0, z + w)], 0.008, 3, closed=True)
    kit.use("plain", WHITE)
    for z in (fore - 0.4, gate + 2.0):
        kit.beam((-half + 0.1, at(z), z), (half - 0.1, at(z), z), 0.12, 0.16, 0.012)
    kit.beam((-half + 0.1, at(gate + 0.4), gate + 0.4), (half - 0.1, at(gate + 2.0), gate + 2.0), 0.07, 0.1, 0.0)
    kit.beam((half - 0.1, at(gate + 0.4), gate + 0.4), (-half + 0.1, at(gate + 2.0), gate + 2.0), 0.07, 0.1, 0.0)
    kit.use("plain", (1, 1, 1), "accent")
    kit.box((-half - 0.12, at(back) - 0.34, back - 0.32), (half + 0.12, at(back) + 0.3, back + 0.42), 0.03, 0)
    kit.density = 0.0
    with kit.at(0.0, high - 0.5, gate + 0.16):
        b.wall_lamp(kit)


# --- what stands on the banks ------------------------------------------------------------------

def lantern(kit, high=3.5):
    """A cast iron post with a lantern of glass on it."""
    iron = (0.55, 0.68, 0.62)
    kit.density = 0.0
    kit.use("iron", iron)
    kit.turned([(0.17, -0.05), (0.17, 0.06), (0.14, 0.1), (0.13, 0.42), (0.09, 0.52), (0.11, 0.6), (0.06, 0.68),
                (0.05, high - 0.5), (0.075, high - 0.46), (0.045, high - 0.4), (0.04, high - 0.1), (0.1, high - 0.03),
                (0.1, high)], 10)
    kit.tube([(-0.3, high - 0.42, 0), (0.3, high - 0.42, 0)], 0.016, 5)
    a, c, tall = 0.12, 0.2, 0.42
    kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
    ring = lambda r, y: [(-r, y, r), (r, y, r), (r, y, -r), (-r, y, -r)]
    points = ring(a, high + 0.02) + ring(c, high + tall)
    faces = [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
    kit.add(points, faces, [(0, 0), (1, 0), (1, 1), (0, 1)] * 4)
    kit.use("iron", iron)
    for i in range(4):
        kit.beam(points[i], points[i + 4], 0.026, 0.026, 0.0)
        kit.beam(points[i + 4], points[(i + 1) % 4 + 4], 0.035, 0.035, 0.0)
        kit.beam(points[i], points[(i + 1) % 4], 0.026, 0.026, 0.0)
    with kit.at(0.0, high + tall, 0.0, turn=45):
        kit.turned([(0.34, 0.0), (0.16, 0.14), (0.13, 0.2), (0.0, 0.24)], 6)
        kit.turned([(0.03, 0.22), (0.045, 0.3), (0.0, 0.38)], 7)


def railing(kit, x0, x1, z, gap=1.9):
    """Iron posts with two bars along the edge of the water."""
    kit.density = 0.0
    count = max(1, round((x1 - x0) / gap))
    for i in range(count + 1):
        with kit.at(x0 + (x1 - x0) * i / count, 0.03, z):
            kit.use("iron", (0.5, 0.62, 0.57))
            kit.turned([(0.06, 0.0), (0.05, 0.05), (0.03, 0.08), (0.026, 0.86), (0.05, 0.9), (0.05, 0.95),
                        (0.0, 1.0)], 8)
    for y, r in ((0.9, 0.022), (0.5, 0.016)):
        kit.use("iron", (0.5, 0.62, 0.57))
        kit.tube([(x0, y + 0.03, z), (x1, y + 0.03, z)], r, 6)


def chair(kit, paint):
    kit.use("steel", (0.25, 0.27, 0.27))
    for x in (-0.18, 0.18):
        kit.tube([(x, 0.0, 0.19), (x, 0.44, 0.17), (x, 0.44, -0.17), (x, 0.86, -0.24)], 0.011, 4)
        kit.tube([(x, 0.0, -0.22), (x, 0.44, -0.12)], 0.011, 4)
    kit.use("timber", *paint)
    for i in range(4):
        z = 0.14 - i * 0.1
        kit.box((-0.2, 0.445, z - 0.04), (0.2, 0.463, z + 0.04), 0.0, 0)
    for y in (0.62, 0.76):
        kit.box((-0.2, y, -0.235), (0.2, y + 0.09, -0.215), 0.0, 0)


def table(kit, paint=((0.9, 0.88, 0.82), "own"), chairs=(0, 130, 235), cups=True):
    kit.density = 0.0
    kit.use("iron")
    kit.turned([(0.24, 0.0), (0.22, 0.03), (0.035, 0.08), (0.03, 0.71)], 10)
    kit.use("plain", (0.88, 0.86, 0.8))
    kit.turned([(0.0, 0.7), (0.36, 0.71), (0.37, 0.735), (0.35, 0.745), (0.0, 0.745)], 16)
    if cups:
        kit.use("plain", (0.96, 0.95, 0.92))
        for x, z in ((0.17, 0.08), (-0.14, -0.12)):
            with kit.at(x, 0.745, z):
                kit.turned([(0.0, 0.0), (0.065, 0.008), (0.03, 0.01), (0.042, 0.07), (0.034, 0.07), (0.0, 0.03)], 9)
    for turn in chairs:
        a = math.radians(turn)
        with kit.at(math.sin(a) * 0.68, 0.0, math.cos(a) * 0.68, turn=turn + 180 + kit.between(-14, 14)):
            chair(kit, paint)


def parasol(kit, by="accent"):
    """A sunshade in two colours over a table."""
    kit.density = 0.0
    kit.use("timber", (0.8, 0.66, 0.48))
    kit.tube([(0, 0.0, 0), (0, 2.62, 0)], 0.022, 6)
    for i in range(8):
        kit.use("canvas", (1, 1, 1) if i % 2 == 0 else (0.94, 0.91, 0.82), by if i % 2 == 0 else "own")
        rows = [(1.42, 1.98), (1.4, 2.13), (0.75, 2.44), (0.0, 2.6)]
        corners = lambda r, y: [(math.sin(a) * r, y, math.cos(a) * r) for a in (i * math.pi / 4,
                                                                                (i + 1) * math.pi / 4)]
        kit.surface([corners(r, y) for r, y in rows])
        kit.surface([corners(r - 0.01, y - 0.012) for r, y in rows], flip=True)


def board(kit):
    """A chalk board that folds, with a few lines on it that nobody can read."""
    kit.density = 0.0
    for s, turn in ((1, 0), (-1, 180)):
        with kit.at(0.0, 0.0, s * 0.2, turn=turn, tilt=-11):
            kit.use("timber", (0.6, 0.42, 0.28))
            kit.box((-0.31, 0.0, -0.02), (0.31, 1.02, 0.02), 0.01, 1)
            kit.use("plain", (0.13, 0.15, 0.15))
            kit.box((-0.26, 0.2, 0.02), (0.26, 0.96, 0.026), 0.0)
            kit.use("plain", (0.85, 0.85, 0.8))
            for i, long in enumerate((0.3, 0.18, 0.22, 0.14)):
                kit.box((-0.2, 0.82 - i * 0.13, 0.026), (-0.2 + long, 0.845 - i * 0.13, 0.028), 0.0)


def tub(kit):
    """A small round tree in a wooden tub."""
    kit.density = 0.0
    kit.use("timber", (0.5, 0.4, 0.3))
    kit.turned([(0.2, 0.0), (0.25, 0.4), (0.22, 0.4), (0.21, 0.35), (0.0, 0.35)], 12)
    kit.use("iron")
    kit.turned([(0.212, 0.08), (0.224, 0.08), (0.23, 0.12), (0.218, 0.12)], 12)
    kit.use("bark")
    kit.tube([(0, 0.33, 0), (0, 0.95, 0)], 0.022, 5)
    for i in range(34):
        a, up = i * 2.39996, 1.0 - 2.0 * (i + 0.5) / 34
        r = 0.23 * math.sqrt(1 - up * up)
        kit.use("moss", (0.75, 0.95, 0.75)).shade(0.2)
        with kit.at(math.sin(a) * r, 1.12 + up * 0.23, math.cos(a) * r, turn=i * 47, tilt=i * 31):
            kit.turned([(0.0, -0.08), (0.095, 0.0), (0.0, 0.08)], 5)


def post_box(kit):
    kit.density = 0.0
    kit.use("steel", (1, 1, 1), "accent")
    kit.box((-0.24, 0.55, -0.17), (0.24, 1.22, 0.17), 0.04, 1)
    kit.use("iron")
    kit.box((-0.05, 0.0, -0.05), (0.05, 0.56, 0.05), 0.01, 1)
    kit.use("plain", (0.1, 0.1, 0.1))
    kit.box((-0.15, 1.02, 0.165), (0.15, 1.05, 0.175), 0.0)
