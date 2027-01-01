# SPDX-License-Identifier: GPL-2.0-or-later
"""What lies flat: the felt, the pebbles and the slabs of the roof, and the
streets, the blocks, the river and the hill far below. Imported by
rooftop_gathered.py."""
import math

import numpy as np

import ashore
import rooftop_plan as p

SLAB = (0.98, 0.95, 0.9)
FELTS = [(0.86, 0.87, 0.9), (0.78, 0.8, 0.84), (0.92, 0.91, 0.9)]
ROAD, KERB = (0.72, 0.72, 0.76), (0.8, 0.79, 0.78)


def around(hole, box):
    """What is left of a rectangle outside another: x0, x1, z0, z1 of both."""
    a, c, e, f = hole
    x0, x1, z0, z1 = box
    if x1 <= a or x0 >= c or z1 <= e or z0 >= f:
        return [box]
    low, high = max(z0, e), min(z1, f)
    parts = [(x0, x1, z0, low), (x0, x1, high, z1), (x0, a, low, high), (c, x1, low, high)]
    return [q for q in parts if q[1] - q[0] > 0.01 and q[3] - q[2] > 0.01]


def walks():
    """Slabs on the roof: around the cage, to the hut, the deck and the loft,
    and to what has to be looked after."""
    w, d = p.CAGE_X + p.WALK, p.CAGE_Z + p.WALK
    ring = [(-w, w, -d, -p.CAGE_Z + 0.02), (-w, w, p.CAGE_Z - 0.02, d),
            (-w, -p.CAGE_X + 0.02, -p.CAGE_Z + 0.02, p.CAGE_Z - 0.02),
            (p.CAGE_X - 0.02, w, -p.CAGE_Z + 0.02, p.CAGE_Z - 0.02)]
    return ring + [(p.HUT[0] - 1.1, p.HUT[0] + 1.1, p.HUT[1], -d), (-16.2, -14.2, p.DECK_Z[1], -d),
                   (-27.2, -w, -9.6, -8.4), (-27.9, -26.7, -7.6, 11.6), (w, 26.2, -12.8, -11.6), (w, 26.0, 9.4, 10.6),
                   (-5.0, 5.0, -17.4, -d), (-9.4, -8.2, d, 17.4)]


def _edges(kit, box):
    """The low edges of a walk of slabs."""
    x0, x1, z0, z1 = box
    top = p.SLABS
    kit.use("concrete", (0.7, 0.68, 0.64))
    for q, r in (((x0, z1), (x1, z1)), ((x1, z1), (x1, z0)), ((x1, z0), (x0, z0)), ((x0, z0), (x0, z1))):
        long = abs(r[0] - q[0]) + abs(r[1] - q[1])
        kit.add([(q[0], 0.0, q[1]), (r[0], 0.0, r[1]), (r[0], top, r[1]), (q[0], top, q[1])], [[0, 1, 2, 3]],
                [(0, 0), (long, 0), (long, top), (0, top)])


def ground(kit, thing):
    """The roof. Its first chart is all of it: tufts of moss and grass look
    their light up there. The edges of the slabs go to `thing`."""
    chart = ashore._chart(kit, 2 * p.ROOF_X, p.ROOF_NEAR - p.ROOF_FAR, 14.0)
    origin = (-p.ROOF_X, p.ROOF_NEAR)

    def lay(box, layer, paint, y, holes=(), **more):
        parts = [box]
        for hole in holes:
            parts = [q for part in parts for q in around(hole, part)]
        for part in parts:
            ashore._piece(kit, chart, origin, part, layer, paint=paint, y=y, waves=0.0, cell=3.0, **more)

    cage = (-p.CAGE_X + 0.02, p.CAGE_X - 0.02, -p.CAGE_Z + 0.02, p.CAGE_Z - 0.02)
    paths = walks()
    # Pebbles along the upstand.
    w = 1.15
    a, c, e, f = -p.ROOF_X + p.THICK, p.ROOF_X - p.THICK, p.ROOF_FAR + p.THICK, p.ROOF_NEAR - p.THICK
    for box in ((a, c, e, e + w), (a, c, f - w, f), (a, a + w, e + w, f - w), (c - w, c, e + w, f - w)):
        lay(box, "ballast", (0.92, 0.89, 0.84), p.PEBBLES, paths)
    # Inside them sheets of felt in fields, each rolled out another way,
    # around the walks. Nothing lies under anything: what does is dark on the
    # map they share.
    a, c, e, f = a + w, c - w, e + w, f - w
    x, z = p.CAGE_X, p.CAGE_Z
    fields = [(a, -12.0, e, -z), (-12.0, 9.0, e, -z), (9.0, c, e, -z), (a, -x, -z, 2.0), (a, -x, 2.0, z),
              (x, c, -z, -2.0), (x, c, -2.0, z), (a, 3.0, z, f), (3.0, c, z, f)]
    for i, box in enumerate(fields):
        lay(box, "felt", FELTS[i % 3], p.FELT, (cage, *paths), turned=i % 2 == 1)
    # A strip of zinc keeps the pebbles where they are.
    thing.density = 0.0
    thing.use("steel", (0.5, 0.52, 0.53))
    t = 0.03
    for box in ((a - t, c + t, e - t, e), (a - t, c + t, f, f + t), (a - t, a, e, f), (c, c + t, e, f)):
        parts = [box]
        for hole in paths:
            parts = [q for part in parts for q in around(hole, part)]
        for x0, x1, z0, z1 in parts:
            thing.box((x0, -0.02, z0), (x1, 0.05, z1), 0.0, 0)
    for box in paths:
        lay(box, "flags", SLAB, p.SLABS)
        _edges(thing, box)


# --- far below ------------------------------------------------------------------------------

## The blocks between the streets, as ranges of x and of z.
COLUMNS = [(-230.0, -198.0), (-186.0, -154.0), (-142.0, -110.0), (-98.0, -78.0), (-66.0, -47.0), (-31.0, 5.0),
           (21.0, 31.0),
           (47.0, 66.0), (78.0, 98.0), (110.0, 142.0), (154.0, 186.0), (198.0, 230.0)]
ROWS = [(-226.0, -192.0), (-180.0, -147.0), (-135.0, -104.0), (-90.0, -37.0), (-21.0, 19.0), (35.0, 54.0), (66.0, 86.0),
        (98.0, 126.0), (138.0, 166.0), (178.0, 210.0)]


def blocks():
    """Every block: x0, x1, z far, z front. Behind the camera and beside the
    roof the two columns in the middle are one."""
    out = []
    for e, f in ROWS:
        for a, c in COLUMNS:
            if f > -30.0 and a == -31.0:
                continue
            if f > -30.0 and a == 21.0:
                a = -31.0
            out.append((a, c, e, f))
    return out


def hill(x, z):
    """How high the land is behind the river and at the edge of the world."""
    wave = math.sin(x * 0.013 + 1.0) * 5.0 + math.sin(x * 0.031 - z * 0.011) * 2.6 + math.sin(x * 0.0071 + 2.2) * 7.0
    t = min(max((p.HILL - z) / 190.0, 0.0), 1.0)
    rise = t * t * (3.0 - 2.0 * t)
    return p.STREET + rise * (43.0 + wave) + 2.0 * min(t * 8.0, 1.0)


def streets(kit, sharp):
    """The land the city stands on, in the materials of the ground; `sharp`
    takes the lines on the roads."""
    near = (-112.0, 112.0, -140.0, 92.0)
    chart = ashore._chart(kit, near[1] - near[0], near[3] - near[2], 1.6)
    origin = (near[0], near[3])
    own = (-p.ROOF_X, p.ROOF_X, p.ROOF_FAR, p.ROOF_NEAR)
    # Nothing lies under the tower itself, where the cage is.
    under = (own[0] + 1.0, own[1] - 1.0, own[2] + 1.0, own[3] - 1.0)
    for part in around(under, near):
        ashore._piece(kit, chart, origin, part, "asphalt", paint=ROAD, y=p.STREET, waves=0.0, cell=29.0)
    for a, c, e, f in blocks():
        if (a, e) == (-31.0, -21.0):
            a, c, e, f = own
        w = 2.2
        box = (a - w, c + w, e - w, f + w)
        if box[0] > near[0] and box[1] < near[1] and box[2] > near[2] and box[3] < near[3]:
            for part in around(under, box):
                ashore._piece(kit, chart, origin, part, "flags", paint=KERB, y=p.PAVEMENT, waves=0.0, cell=30.0)
        else:
            kit.density = 0.0
            kit.use("flags", KERB)
            _plate(kit, box, p.PAVEMENT)
    kit.density = 0.0
    kit.use("asphalt", ROAD)
    avenue = (-1.0, 27.0, p.RIVER[1], near[2])
    for box in around(near, (-p.RING, p.RING, near[2], p.RING)) + around(avenue,
                                                                         (-p.RING, p.RING, p.RIVER[1], near[2])):
        _plate(kit, box, p.STREET, 70.0)
    # The rest of the boulevard, which one looks along, has its shadows too.
    chart = ashore._chart(kit, avenue[1] - avenue[0], avenue[3] - avenue[2], 1.6)
    ashore._piece(kit, chart, (avenue[0], avenue[3]), avenue, "asphalt", paint=ROAD, y=p.STREET, waves=0.0, cell=29.0)
    kit.density = 0.0
    # A green on the far bank, and walks along the water.
    kit.use("lawn", (0.8, 0.85, 0.75))
    _plate(kit, (-p.RING, p.RING, p.HILL + 2.0, p.RIVER[0]), p.STREET, 60.0)
    kit.use("flags", KERB)
    for z0, z1 in ((p.RIVER[1], p.RIVER[1] + 6.0), (p.RIVER[0] - 4.0, p.RIVER[0])):
        _plate(kit, (-p.RING, p.RING, z0, z1), p.STREET + 0.3, 60.0)
    # The river: dark glass that shows the sky.
    kit.use("lawn", (0.2, 0.0, 0.0), "glass")
    _plate(kit, (-p.RING, p.RING, *p.RIVER), p.STREET - 1.2, 120.0)
    kit.use("granite", (0.8, 0.78, 0.74))
    for z, flip in ((p.RIVER[0], False), (p.RIVER[1], True)):
        row = [(x, z) for x in np.linspace(-p.RING, p.RING, 13)]
        kit.surface([[(x, p.STREET - 1.3, z_) for x, z_ in row], [(x, p.STREET + 0.3, z_) for x, z_ in row]], flip=flip)
    _lines(sharp)


def _plate(kit, box, y, cell=1000.0):
    x0, x1, z0, z1 = box
    nx, nz = max(1, round((x1 - x0) / cell)), max(1, round((z1 - z0) / cell))
    kit.surface([[(x, y, z) for x in np.linspace(x0, x1, nx + 1)] for z in np.linspace(z1, z0, nz + 1)])


def _lines(kit):
    """White lines down the boulevard and across the junctions."""
    y = p.STREET + 0.02

    def line(x0, x1, z0, z1):
        kit.add([(x0, y, z1), (x1, y, z1), (x1, y, z0), (x0, y, z0)], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])

    kit.density = 0.0
    kit.use("plain", (0.8, 0.8, 0.78))
    middle = sum(p.BOULEVARD) / 2
    for z in np.arange(-233.0, -40.0, 5.0):
        if not p.CROSSING[0] - 1 < z < p.CROSSING[1] + 1:
            line(middle - 0.1, middle + 0.1, z, z + 2.4)
    for x in np.arange(-60.0, 62.0, 5.0):
        for z in (sum(p.FAR_STREET) / 2, sum(p.NEAR_STREET) / 2):
            line(x, x + 2.4, z - 0.1, z + 0.1)
    for s in (-1, 1):
        for z in np.arange(-84.0, 50.0, 5.0):
            line(s * 39.0 - 0.1, s * 39.0 + 0.1, z, z + 2.4)
    for x0, x1, z in ((p.BOULEVARD[0] + 2.6, p.BOULEVARD[1] - 2.6, -40.5), (-44.4, -33.8, -40.5), (33.8, 44.4, -40.5),
                      (33.8, 44.4, 22.6), (-44.4, -33.8, 22.6)):
        for x in np.arange(x0, x1, 1.1):
            line(x, x + 0.55, z - 1.5, z + 1.5)


def slope(kit):
    """The hill behind the river and the hills around the rest of the land,
    in the haze."""
    kit.density = 0.0
    kit.use("moss", (0.62, 0.74, 0.62))
    zs = [p.HILL + 2.0, -330.0, -356.0, -384.0, -414.0, -446.0, -480.0]
    xs = np.linspace(-430.0, 430.0, 44)
    kit.surface([[(x, hill(x, z), z) for x in xs] for z in zs])
    # A ring of far hills that closes the picture on all sides, and hides
    # where the land ends.
    for radius, high, tone, seed in ((p.RING - 30.0, 13.0, (0.5, 0.6, 0.58), 1.0),
                                     (p.RING, 27.0, (0.55, 0.62, 0.68), 4.0)):
        kit.use("moss", tone)
        rows = [[], [], []]
        for i in range(97):
            a = 2 * math.pi * i / 96
            top = p.STREET + 42.0 + high * (0.62 + 0.2 * math.sin(a * 5 + seed) + 0.16 * math.sin(a * 11 + 2 * seed)
                                            + 0.1 * math.sin(a * 23 + seed))
            for row, r, y in zip(rows, (radius - 90.0, radius - 30.0, radius),
                                 (p.STREET - 0.5, top * 0.45 + p.STREET * 0.55, top)):
                row.append((math.sin(a) * r, y, math.cos(a) * r))
        kit.surface(rows, flip=True)
