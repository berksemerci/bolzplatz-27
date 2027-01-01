# SPDX-License-Identifier: GPL-2.0-or-later
"""The paving of the market square: setts laid in arcs between bands of pale
stone, a ring of them around the fountain, walks of slabs along the houses,
the lanes and the land as far as one can see. Imported by
market_gathered.py."""
import math

import numpy as np

import ashore
import market_plan as p

PALE = (1.0, 0.97, 0.89)
SETTS = [(1.0, 0.93, 0.84), (0.94, 0.9, 0.84), (1.0, 0.95, 0.88), (0.9, 0.88, 0.84)]
## The middles of the bands of pale stone, and how wide they are.
BANDS_X = [-37.2, -30.4, -23.8, -15.9, -8.0, 0.0, 8.0, 15.9, 23.8, 30.4, 37.2]
BANDS_Z = [-28.7, -21.5, -15.9, -7.9, 0.0, 7.9, 15.9, 22.3, 28.7]
BAND = 0.46


def _around_cage(x0, x1, z0, z1):
    """What is left of a rectangle outside the cage."""
    cx, cz = p.CAGE_X - 0.3, p.CAGE_Z - 0.3
    if x1 <= -cx or x0 >= cx or z1 <= -cz or z0 >= cz:
        return [(x0, x1, z0, z1)]
    out = []
    if z0 < -cz:
        out.append((x0, x1, z0, -cz))
    if z1 > cz:
        out.append((x0, x1, cz, z1))
    low, high = max(z0, -cz), min(z1, cz)
    if x0 < -cx:
        out.append((x0, -cx, low, high))
    if x1 > cx:
        out.append((cx, x1, low, high))
    return out


def _arcs(kit, chart, origin, box, paint, turned=False, wide=1.52, rise=0.3, y=p.GROUND):
    """Setts laid in arcs side by side, as pavers do: the courses of the
    pattern bend, the ground stays flat."""
    x0, x1, z0, z1 = box
    kit.use("setts", paint)
    a0, a1, b0, b1 = (x0, x1, z0, z1) if not turned else (z0, z1, x0, x1)
    first, last = math.floor(a0 / wide), math.ceil(a1 / wide)
    stops = sorted({a0, a1, *[v for k in range(first, last + 1) for f in (0.0, 0.12, 0.3, 0.5, 0.7, 0.88)
                              if a0 < (v := (k + f) * wide) < a1]})
    across = np.linspace(b0, b1, max(1, round((b1 - b0) / 4.0)) + 1)
    points, faces, uv, light = [], [], [], []
    for b in across:
        for a in stops:
            points.append((a, y, b) if not turned else (b, y, a))
    n = len(stops)
    for i in range(len(across) - 1):
        for j in range(n - 1):
            c = i * n + j
            ring = [c, c + n, c + n + 1, c + 1]
            if turned:
                ring = ring[::-1]
            faces.append(ring)
            for k in ring:
                a, b = stops[k % n], across[k // n]
                t = 2.0 * (a / wide - math.floor(a / wide)) - 1.0
                uv.append((a, b + rise * (1.0 - t * t)))
                x, _, z = points[k]
                light.append((x - origin[0], origin[1] - z))
    kit.density = 1.0
    kit.add(points, faces, uv, light, [chart - len(kit.charts)] * len(faces), [])


def _ring(kit, chart, origin, centre, r0, r1, layer, paint, y, sides=48):
    """A flat ring whose stones lie around its middle."""
    kit.use(layer, paint)
    points, faces, uv, light = [], [], [], []
    for r in (r0, r1):
        for i in range(sides + 1):
            a = 2 * math.pi * i / sides
            points.append((centre[0] + math.sin(a) * r, y, centre[1] + math.cos(a) * r))
    for i in range(sides):
        ring = [i, i + sides + 1, i + sides + 2, i + 1]
        faces.append(ring)
        for k in ring:
            x, _, z = points[k]
            uv.append(((k % (sides + 1)) / sides * round(math.pi * (r0 + r1) / kit.metres) * kit.metres,
                       r0 if k <= sides else r1))
            light.append((x - origin[0], origin[1] - z))
    kit.density = 1.0
    kit.add(points, faces, uv, light, [chart - len(kit.charts)] * len(faces), [])


def ground(kit):
    """All of it. The first chart is the square itself: tufts of grass look
    their light up there."""
    x0, x1, z0, z1 = p.LIT
    square = ashore._chart(kit, x1 - x0, z1 - z0, 11.5)
    origin = (x0, z1)

    def lay(box, layer, paint=(1, 1, 1), **more):
        for part in _around_cage(*box):
            ashore._piece(kit, square, origin, part, layer, paint=paint, waves=0.0, cell=4.0, **more)

    half = BAND / 2
    edges_x = [(a + half, c - half) for a, c in zip(BANDS_X, BANDS_X[1:])]
    edges_z = [(a + half, c - half) for a, c in zip(BANDS_Z, BANDS_Z[1:])]
    for i, (a, c) in enumerate(edges_x):
        for j, (e, f) in enumerate(edges_z):
            for part in _around_cage(a, c, e, f):
                if part[1] - part[0] < 1.2 or part[3] - part[2] < 1.2:
                    lay(part, "setts", SETTS[(i + 2 * j) % 4])
                else:
                    _arcs(kit, square, origin, part, SETTS[(i + 2 * j) % 4], turned=abs(a + c) > 48.0)
    for x in BANDS_X:
        lay((x - half, x + half, BANDS_Z[0], BANDS_Z[-1]), "granite", PALE, turned=True)
    for z in BANDS_Z:
        for a, c in zip(BANDS_X, BANDS_X[1:]):
            lay((a + half, c - half, z - half, z + half), "granite", PALE)
    # What is left between the last bands and the walks.
    walk = p.FAR_FRONT + p.PAVEMENT
    lay((x0, x1, walk, BANDS_Z[0] - half), "setts", SETTS[1])
    lay((x0, x1, BANDS_Z[-1] + half, z1), "setts", SETTS[1])
    for s in (-1, 1):
        a, c = sorted((s * (BANDS_X[-1] + half), s * x1))
        lay((a, c, BANDS_Z[0], BANDS_Z[-1]), "setts", SETTS[1])
    # Rings around the fountain.
    for r0, r1, layer, paint, y in ((p.FOUNTAIN_R - 0.3, p.FOUNTAIN_R + 0.18, "granite", PALE, 0.012),
                                    (p.FOUNTAIN_R + 0.18, p.FOUNTAIN_R + 0.66, "setts", (0.72, 0.7, 0.68), 0.010),
                                    (p.FOUNTAIN_R + 0.66, p.FOUNTAIN_R + 1.0, "granite", PALE, 0.012)):
        _ring(kit, square, origin, p.FOUNTAIN, r0, min(r1, p.FOUNTAIN[1] - walk), layer, paint, p.GROUND + y)
    # The walk along the far row and the floor of its arcades; the lanes cut it.
    for a, c in ((x0, p.LANE_W[0]), (p.LANE_W[1], p.PLOT[0]), (p.PLOT[1], p.LANE_E[0]), (p.LANE_E[1], x1)):
        lay((a, c, p.FAR_FRONT, walk), "flags", (1.0, 0.95, 0.87), y=p.WALK)
        lay((a, c, z0, p.FAR_FRONT), "flags", (0.92, 0.86, 0.78), y=p.WALK)
    for a, c in (p.LANE_W, p.LANE_E, p.PLOT):
        lay((a, c, z0, walk), "setts", SETTS[3])
    # The lanes behind, the plot, the street the second row stands in.
    far = ashore._chart(kit, 2 * p.OUTER, z0 - p.SECOND, 4.0)
    corner = (-p.OUTER, z0)
    for a, c in (p.LANE_W, p.LANE_E, p.PLOT):
        ashore._piece(kit, far, corner, (a, c, p.FAR_FRONT - p.DEEP, z0), "setts", paint=SETTS[3], waves=0.0)
    ashore._piece(kit, far, corner, (-p.OUTER, p.OUTER, p.SECOND, p.FAR_FRONT - p.DEEP), "setts", paint=SETTS[1],
                  cell=8.0, waves=0.0)
    for s in (-1, 1):
        # Streets that lead away at the corners, and the floor of the arcades.
        for z_0, z_1, side in ((p.FAR_FRONT, p.SIDE_Z[0], True), (p.SIDE_Z[1], p.NEAR_FRONT, False)):
            a, c = sorted((s * p.SIDE_FRONT, s * 90.0))
            street = ashore._chart(kit, c - a, z_1 - z_0, 4.0)
            ashore._piece(kit, street, (a, z_1), (a, c, z_0, z_1), "setts", paint=SETTS[3], cell=4.0, waves=0.0)
        a, c = sorted((s * p.SIDE_FRONT, s * (p.SIDE_FRONT + p.ARCADE + 0.3)))
        floor = ashore._chart(kit, c - a, p.SIDE_Z[1] - p.SIDE_Z[0], 5.0)
        ashore._piece(kit, floor, (a, p.SIDE_Z[1]), (a, c, *p.SIDE_Z), "flags", y=p.WALK, waves=0.0, cell=6.0)
    # Land further away: nobody walks there, one only sees over it.
    for a, c, e, f in ((-420, 420, p.NEAR_FRONT, 420), (-420, 420, -420, p.SECOND),
                       (-420, -p.SIDE_FRONT, p.SIDE_Z[0], p.SIDE_Z[1]), (p.SIDE_FRONT, 420, *p.SIDE_Z),
                       (-420, -90, p.FAR_FRONT, p.SIDE_Z[0]), (90, 420, p.FAR_FRONT, p.SIDE_Z[0]),
                       (-420, -90, p.SIDE_Z[1], p.NEAR_FRONT), (90, 420, p.SIDE_Z[1], p.NEAR_FRONT),
                       (-420, -p.OUTER, p.SECOND, p.FAR_FRONT), (p.OUTER, 420, p.SECOND, p.FAR_FRONT),
                       (-p.OUTER, p.OUTER, p.FAR_FRONT - p.DEEP, z0)):
        land = ashore._chart(kit, c - a, f - e, 0.25)
        ashore._piece(kit, land, (a, f), (a, c, e, f), "asphalt", cell=60.0, y=-0.12)


def edging(kit):
    """Kerbs along the walks."""
    kit.density = 0.0
    z = p.FAR_FRONT + p.PAVEMENT
    for a, c in ((-60.0, p.LANE_W[0]), (p.LANE_W[1], p.PLOT[0]), (p.PLOT[1], p.LANE_E[0]), (p.LANE_E[1], 60.0)):
        ashore._strip(kit, (a, z), (c, z), p.WALK + 0.012, 0.2, 1.3, edge=0.014 if abs(a + c) < 50 else 0.0)
        for x in (a, c):
            if abs(x) < 59.0:
                ashore._strip(kit, (x, z), (x, p.FAR_FRONT), p.WALK + 0.012, 0.16, 1.0)
    for s in (-1, 1):
        ashore._strip(kit, (s * p.SIDE_FRONT, p.SIDE_Z[0]), (s * p.SIDE_FRONT, p.SIDE_Z[1]), p.WALK + 0.012, 0.2, 1.8)
