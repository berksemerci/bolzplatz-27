# SPDX-License-Identifier: GPL-2.0-or-later
"""The ground of the allotments: grass, paths of cinders and slabs, lanes of
gravel and the dug earth of the beds, and the land around them. Imported by
allotments.py."""
import math

import numpy as np

import ashore
import lawns
import plots as p

## What a path is made of, and its paint.
MADE_OF = {"gravel": ("gravel", (1, 1, 1)), "cinders": ("gravel", (0.72, 0.66, 0.62)),
           "slabs": ("flags", (1.0, 0.97, 0.9)),
           "road": ("asphalt", (1, 1, 1))}
GRASS = (1, 1, 1)
SOIL, DUST = (0.86, 0.8, 0.76), (1.0, 0.98, 0.94)
## How high the earth lies in a bed, and in one that boards hold.
HEAPED, BOARDED = 0.09, 0.15


def _around(box, inset=0.0, step=1.3):
    """The edge of a box in steps, cut off where the chart of light ends."""
    x0, x1, z0, z1 = box[0] + inset, box[1] - inset, box[2] + inset, box[3] - inset
    x0, x1, z0, z1 = max(x0, p.LIT[0]), min(x1, p.LIT[1]), max(z0, p.LIT[2]), min(z1, p.LIT[3])
    if x1 - x0 < 0.05 or z1 - z0 < 0.05:
        return None
    line = []
    for a, c in (((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))):
        count = max(1, math.ceil(math.hypot(c[0] - a[0], c[1] - a[1]) / step))
        line += [(a[0] + (c[0] - a[0]) * i / count, a[1] + (c[1] - a[1]) * i / count) for i in range(count)]
    return line


def ground(kit):
    """All one can walk on around the cage, lit by one chart."""
    x0, x1, z0, z1 = p.LIT
    here = ashore._chart(kit, x1 - x0, z1 - z0, 10.5)
    X, Z = p.CAGE_X - 0.3, p.CAGE_Z - 0.3
    loops = [_around((-X, X, -Z, Z))]
    for way in p.WAYS:
        loops.append(_around(way))
    for bed in p.BEDS:
        loops.append(_around(bed))
        if not bed[5]:
            loops.append(_around(bed, 0.2, 2.0))
    loops += [_around(box) for box in p.BARE]
    points, faces = lawns.cut([], [loop for loop in loops if loop], 2.3, p.LIT)
    corners = [f for f in faces if len(f) == 3]
    x, z = np.array([points[list(f)].mean(0) for f in corners]).T
    left = ~((np.abs(x) < X) & (np.abs(z) < Z))
    heap = np.zeros(len(points))
    for bed in p.BEDS:
        inner = np.clip(-p.beyond(bed, points[:, 0], points[:, 1]) / 0.2, 0.0, 1.0)
        heap = np.maximum(heap, HEAPED * inner)
    kinds = []
    boards, beds = np.zeros(len(x), dtype=bool), np.zeros(len(x), dtype=bool)
    for bed in p.BEDS:
        if bed[5]:
            boards |= p.boxed(bed, x, z)
        else:
            beds |= p.boxed(bed, x, z)
    kinds.append((left & boards, "earth", SOIL, BOARDED))
    left &= ~boards
    kinds.append((left & beds, "earth", SOIL, None))
    left &= ~beds
    dust = np.zeros(len(x), dtype=bool)
    for box in p.BARE:
        dust |= p.boxed(box, x, z)
    kinds.append((left & dust, "earth", DUST, 0.0))
    left &= ~dust
    for what, (layer, paint) in MADE_OF.items():
        mine = np.zeros(len(x), dtype=bool)
        for way in p.WAYS:
            if way[4] == what:
                mine |= p.boxed(way, x, z)
        kinds.append((left & mine, layer, paint, 0.0))
        left &= ~mine
    kinds.append((left, "lawn", GRASS, 0.0))
    for mine, layer, paint, lift in kinds:
        used = [f for f, m in zip(corners, mine) if m]
        if not used:
            continue
        kit.use(layer, paint)
        order = sorted({i for f in used for i in f})
        place = {i: k for k, i in enumerate(order)}
        flat, uv, light = [], [], []
        for f in used:
            a, b, c = points[list(f)]
            # Seen from above.
            turn = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            f = f if turn < 0 else f[::-1]
            flat.append([place[i] for i in f])
            for i in f:
                uv.append((points[i][0], -points[i][1]))
                light.append((points[i][0] - x0, z1 - points[i][1]))
        kit.density = 1.0
        kit.add([(points[i][0], p.GROUND + lawns._uneven(*points[i]) + (heap[i] if lift is None else lift),
                  points[i][1])
                 for i in order], flat, uv, light, [here - len(kit.charts)] * len(flat), [])
    outside(kit)


def outside(kit):
    """The next allotments, gardens and streets, then fields."""
    x0, x1, z0, z1 = p.LIT
    end, near, far = p.END_HOMES, p.NEAR_HOMES, -76.0

    def lay(box, layer, y, density, cell=6.0, paint=(1, 1, 1)):
        a, c, d, e = box
        chart = ashore._chart(kit, c - a, e - d, density)
        ashore._piece(kit, chart, (a, e), box, layer, cell=cell, y=y, paint=paint)

    for box in ((-end, x0, z0, z1), (x1, end, z0, z1), (-end, end, z1, near)):
        lay(box, "lawn", p.GROUND - 0.03, 1.6)
    lay((-120.0, 120.0, far, z0), "lawn", p.GROUND - 0.03, 1.0)
    # The way to the church.
    lay((12.9, 14.5, -85.3, z0), "gravel", p.GROUND - 0.005, 1.6)
    for s in (-1, 1):
        a, c = sorted((s * abs(x0), s * end))
        for z_low, z_high in (p.LANE, p.NEAR_LANE):
            lay((a, c, z_low, z_high), "gravel", p.GROUND - 0.005, 1.6)
        # What others grow there, seen from far away.
        for i, z in enumerate((-29.0, -22.0, -14.5, -8.0, -1.5, 5.0, 12.0, 19.0)):
            a, c = sorted((s * (49.0 + 2.0 * (i % 2)), s * (59.0 + i % 3)))
            lay((a, c, z - 1.6, z + 1.6), "earth", p.GROUND + 0.01, 1.5, 4.0, SOIL)
        a, c = sorted((s * end, s * 120.0))
        lay((a, c, far, near), "lawn", -0.1, 0.4, 20.0)
    for i in range(8):
        x = -40.0 + i * 11.2
        lay((x - 3.8, x + 3.8, 30.6, 33.6), "earth", p.GROUND + 0.01, 1.5, 4.0, SOIL)
        lay((x - 3.8, x + 3.8, 42.0, 47.0), "earth", p.GROUND + 0.01, 1.0, 4.0, SOIL)
    for box, paint in (((-420, 420, -420, far), (0.95, 0.95, 0.78)), ((-420, 420, near, 420), (0.95, 0.95, 0.78)),
                       ((-420, -120, far, near), (1.0, 0.95, 0.7)), ((120, 420, far, near), (0.9, 0.95, 0.8))):
        lay(box, "lawn", -0.14, 0.15, 60.0, paint)


def boards(kit):
    """Planks around the beds that lie higher, a peg in each corner."""
    kit.density = 0.0
    for x0, x1, z0, z1, _, held in p.BEDS:
        if not held:
            continue
        y0, y1 = p.GROUND - 0.06, p.GROUND + BOARDED + 0.035
        for a, c in (((x0 - 0.03, z0 - 0.03), (x1 + 0.03, z0 + 0.01)), ((x0 - 0.03, z1 - 0.01), (x1 + 0.03, z1 + 0.03)),
                     ((x0 - 0.03, z0), (x0 + 0.01, z1)), ((x1 - 0.01, z0), (x1 + 0.03, z1))):
            kit.use("timber", (0.86, 0.72, 0.55)).shade(0.1)
            kit.box((a[0], y0, a[1]), (c[0], y1, c[1]), 0.0)
        kit.use("timber", (0.66, 0.53, 0.4))
        for x in (x0 - 0.03, x1 + 0.03):
            for z in (z0 - 0.03, z1 + 0.03):
                kit.box((x - 0.035, y0, z - 0.035), (x + 0.035, y1 + 0.04, z + 0.035), 0.0, 1)
