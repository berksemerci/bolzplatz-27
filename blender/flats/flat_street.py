# SPDX-License-Identifier: GPL-2.0-or-later
"""The streets between the blocks and what stands on them: paving, a zebra
crossing, lamps, a bus stop, a telephone box, a playground, a table for table
tennis, the newspaper kiosk, a fountain. Imported by flat_gathered.py."""
import math

import numpy as np

import ashore
import buildings as b
import flat_plan as p
import flat_shops as shops
import homes

STEEL = (0.62, 0.66, 0.66)
IRON = (0.34, 0.4, 0.39)
GREEN = (0.24, 0.38, 0.33)
OAK = (0.6, 0.5, 0.4)
WHITE = (0.94, 0.92, 0.87)


# --- what lies flat ---------------------------------------------------------------------------

def ground(kit):
    """The island with the cage, the streets and pavements around it, the
    square, the yard behind the far row and the land further on."""
    x0, x1, z0, z1 = p.LIT
    # The first chart: tufts of grass look their light up there.
    here = ashore._chart(kit, x1 - x0, z1 - z0, 11.5)
    origin = (x0, z1)

    def lay(a, c, d, e, layer, **more):
        if c - a > 0.01 and e - d > 0.01:
            ashore._piece(kit, here, origin, (a, c, d, e), layer, **more)

    grass = dict(cell=1.3, high=lambda x, z: 0.035)
    X, Z = p.CAGE_X - 0.3, p.CAGE_Z - 0.3
    near, far = p.STRIP[1], p.STRIP[0]
    lay(-p.EAST, p.EAST, near, -Z, "flags")
    lay(-p.EAST, p.EAST, p.FAR, far, "flags")
    # The strip behind the far fence, from left to right.
    lay(-p.EAST, p.SAND[0], far, near, "flags")
    lay(p.SAND[0], p.SAND[1], far, near, "gravel", paint=(1.0, 0.88, 0.7))
    lay(p.SAND[1], p.LAWNS[0][0], far, near, "flags")
    for a, c in p.LAWNS:
        lay(a, c, far, near, "lawn", **grass)
    lay(-p.WAY, p.WAY, far, near, "clinker")
    lay(p.PLAZA[0], p.PLAZA[1], far, near, "setts", cell=1.3)
    lay(p.PLAZA[1], p.CORNER[0], far, near, "flags")
    lay(p.CORNER[0], p.CORNER[1], far, near, "lawn", **grass)
    lay(p.CORNER[1], p.EAST, far, near, "flags")
    ex0, ex1, ez0, ez1 = p.END_LAWN
    nx0, nx1, nz0, nz1 = p.NEAR_LAWN
    lay(-p.EAST, p.EAST, Z, nz0, "flags")
    lay(-p.EAST, p.EAST, nz1, p.NEAR, "flags")
    lay(-nx0, nx0, nz0, nz1, "clinker")
    for s in (-1, 1):
        def span(u, v):
            return sorted((s * u, s * v))
        lay(*span(nx0, nx1), nz0, nz1, "lawn", **grass)
        lay(*span(nx1, p.EAST), nz0, nz1, "flags")
        lay(*span(X, ex0), -Z, Z, "flags")
        lay(*span(ex0, ex1), ez0, ez1, "lawn", **grass)
        lay(*span(ex0, ex1), -Z, ez0, "flags")
        lay(*span(ex0, ex1), ez1, Z, "flags")
        lay(*span(ex1, p.EAST), -Z, Z, "flags")
    # The far street with setts along its kerbs, where cars stand.
    curb = p.CURB
    lay(x0, x1, p.FAR - 2.1, p.FAR, "setts", y=p.ROAD)
    lay(x0, x1, curb + 2.1, p.FAR - 2.1, "asphalt", y=p.ROAD, high=lambda x, z: 0.03)
    lay(x0, x1, curb, curb + 2.1, "setts", y=p.ROAD)
    # The pavement before the shops: slabs between two bands of small stones.
    lay(x0, x1, curb - 1.15, curb, "clinker", y=p.KERB, paint=(0.9, 0.88, 0.86))
    lay(x0, x1, curb - 3.35, curb - 1.15, "flags", y=p.KERB)
    lay(x0, x1, p.FAR_FRONT, curb - 3.35, "clinker", y=p.KERB, paint=(0.9, 0.88, 0.86))
    sq0, sq1 = p.SQUARE
    lay(x0, sq0, p.SQUARE_BACK, p.FAR_FRONT, "flags", y=p.KERB)
    lay(sq0, sq1, p.SQUARE_BACK, p.FAR_FRONT, "setts", y=p.KERB, cell=1.6, paint=(1.0, 0.97, 0.92))
    lay(sq1, x1, p.FAR_FRONT - p.DEEP - 0.4, p.FAR_FRONT, "flags", y=p.KERB - 0.01)
    lay(sq1, x1, p.YARD_BACK, p.FAR_FRONT - p.DEEP - 0.4, "lawn", cell=3.0, y=0.0)
    # White blocks of the crossing, and the bay where the bus stops.
    for z in np.arange(p.FAR - 0.55, curb + 0.3, -1.0):
        lay(p.ZEBRA[0], p.ZEBRA[1], float(z) - 0.5, float(z), "cast", y=p.ROAD + 0.042, paint=(1.0, 0.98, 0.92))
    # Steel strips of the island are left out: the streets at both ends.
    for s in (-1, 1):
        a, c = sorted((s * p.EAST, s * (p.SIDE_FRONT + 0.4)))
        side = ashore._chart(kit, c - a, 86.0, 6.0)
        corner = (a, 30.0)

        def strip(u, v, layer, **more):
            u, v = sorted((s * u, s * v))
            ashore._piece(kit, side, corner, (u, v, -56.0, 30.0), layer, cell=2.2, **more)
        strip(p.EAST, p.EAST + 2.1, "setts", y=p.ROAD)
        strip(p.EAST + 2.1, p.EAST + p.STREET - 2.1, "asphalt", y=p.ROAD, high=lambda x, z: 0.03)
        strip(p.EAST + p.STREET - 2.1, p.EAST + p.STREET, "setts", y=p.ROAD)
        strip(p.EAST + p.STREET, p.SIDE_FRONT + 0.4, "flags", y=p.KERB)
        on = ashore._chart(kit, c - a, 64.0, 2.0)
        ashore._piece(kit, on, (a, -56.0), (a, c, -120.0, -56.0), "asphalt", cell=6.0, y=p.ROAD)
        # On from there, past the next block.
        a, c = sorted((s * (p.SIDE_FRONT + 0.4), s * p.OUTER))
        for low, high in ((p.FAR_FRONT, p.FAR), (p.NEAR, p.NEAR_FRONT)):
            on = ashore._chart(kit, c - a, high - low, 3.0)
            first = low == p.FAR_FRONT
            edge = curb if first else p.NEAR + p.STREET
            road, walk = ((edge, high), (low, edge)) if first else ((low, edge), (edge, high))
            ashore._piece(kit, on, (a, high), (a, c, *road), "asphalt", cell=4.0, y=p.ROAD + 0.02)
            ashore._piece(kit, on, (a, high), (a, c, *walk), "flags", cell=4.0, y=p.KERB)
    # Behind the camera.
    back = ashore._chart(kit, x1 - x0, p.NEAR_FRONT - p.NEAR, 6.0)
    edge = p.NEAR + p.STREET
    for a, c, layer, y in ((p.NEAR, p.NEAR + 2.1, "setts", p.ROAD),
                           (p.NEAR + 2.1, edge - 2.1, "asphalt", p.ROAD + 0.03),
                           (edge - 2.1, edge, "setts", p.ROAD), (edge, p.NEAR_FRONT, "flags", p.KERB)):
        ashore._piece(kit, back, (x0, p.NEAR_FRONT), (x0, x1, a, c), layer, y=y)
    # Yards, more streets, and what the town stands on.
    for box, layer, paint, y in (
            ((-420, 420, -420, p.SQUARE_BACK), "asphalt", (0.95, 0.95, 0.92), -0.14),
            ((-420, x0 - 10.4, p.SQUARE_BACK, p.NEAR_FRONT), "asphalt", (0.95, 0.95, 0.92), -0.14),
            ((x1 + 10.4, 420, p.SQUARE_BACK, p.NEAR_FRONT), "asphalt", (0.95, 0.95, 0.92), -0.14),
            ((-420, 420, p.NEAR_FRONT, 420), "asphalt", (0.95, 0.95, 0.92), -0.14),
            ((-p.OUTER, -p.BEYOND, p.SQUARE_BACK, p.FAR_FRONT - p.DEEP), "lawn", (0.9, 0.95, 0.85), -0.06),
            ((p.BEYOND, p.OUTER, p.SQUARE_BACK, p.FAR_FRONT - p.DEEP), "lawn", (0.9, 0.95, 0.85), -0.06),
            ((-p.OUTER, -p.SIDE_FRONT - p.DEEP, p.FAR, p.NEAR), "lawn", (0.9, 0.95, 0.85), -0.06),
            ((p.SIDE_FRONT + p.DEEP, p.OUTER, p.FAR, p.NEAR), "lawn", (0.9, 0.95, 0.85), -0.06),
            ((-p.OUTER, p.OUTER, p.NEAR_FRONT + p.DEEP, 59.0), "lawn", (0.9, 0.95, 0.85), -0.06)):
        chart = ashore._chart(kit, box[1] - box[0], box[3] - box[2], 0.3 if box[1] - box[0] > 200 else 1.0)
        ashore._piece(kit, chart, (box[0], box[3]), box, layer, cell=40.0 if box[1] - box[0] > 200 else 8.0, y=y,
                      paint=paint)


def edging(kit):
    """Kerbs of the streets and stones around the grass."""
    kit.density = 0.0
    far, near = p.STRIP
    for a, c in (*p.LAWNS, p.CORNER):
        ashore._strip(kit, (a, near), (c, near), edge=0.014)
        ashore._strip(kit, (a, far), (c, far))
        for x in (a, c):
            ashore._strip(kit, (x, far), (x, near))
    x0, x1, z0, z1 = p.END_LAWN
    a0, a1, n0, n1 = p.NEAR_LAWN
    for s in (-1, 1):
        for x in (x0, x1):
            ashore._strip(kit, (s * x, z0), (s * x, z1), long=1.6)
        for z in (z0, z1):
            ashore._strip(kit, (s * x0, z), (s * x1, z), long=1.3)
        for z in (n0, n1):
            ashore._strip(kit, (s * a0, z), (s * a1, z), long=1.6)
        for x in (a0, a1):
            ashore._strip(kit, (s * x, n0), (s * x, n1), long=1.0)
        # Kerbs: of the island, then of the pavements across the streets.
        ashore._strip(kit, (s * p.EAST, p.FAR), (s * p.EAST, p.NEAR), 0.0, 0.2, 1.6)
        ashore._strip(kit, (s * (p.EAST + p.STREET), p.FAR - 1.0), (s * (p.EAST + p.STREET), p.NEAR), 0.05, 0.2, 1.6)
        ashore._strip(kit, (s * p.EAST, p.CURB), (s * p.EAST, p.SQUARE_BACK), 0.05, 0.2, 2.4)
        ashore._strip(kit, (s * (p.EAST + p.STREET), p.CURB), (s * p.OUTER, p.CURB), 0.05, 0.2, 9.0)
    # It is let down where people cross.
    for a, c in ((-p.EAST, p.ZEBRA[0] - 0.4), (p.ZEBRA[1] + 0.4, p.EAST)):
        ashore._strip(kit, (a, p.FAR), (c, p.FAR), 0.0, 0.2, 1.2)
        ashore._strip(kit, (a, p.CURB), (c, p.CURB), 0.05, 0.2, 1.2, edge=0.014)
    ashore._strip(kit, (p.ZEBRA[0] - 0.4, p.FAR), (p.ZEBRA[1] + 0.4, p.FAR), -0.06, 0.2, 1.2)
    ashore._strip(kit, (p.ZEBRA[0] - 0.4, p.CURB), (p.ZEBRA[1] + 0.4, p.CURB), -0.05, 0.2, 1.2)
    ashore._strip(kit, (-p.EAST, p.NEAR), (p.EAST, p.NEAR), 0.0, 0.2, 2.0)
    ashore._strip(kit, (-p.OUTER, p.NEAR + p.STREET), (p.OUTER, p.NEAR + p.STREET), 0.05, 0.2, 9.0)
    # Drains in the gutters and lids in the road.
    for x, z in ((-16.4, p.FAR - 0.3), (9.4, p.FAR - 0.3), (-9.0, p.CURB + 0.3), (16.0, p.CURB + 0.3),
                 (26.0, p.FAR - 0.3)):
        with kit.at(x, p.ROAD + 0.004, z):
            drain(kit)
    for x, z in ((-7.2, -24.6), (13.5, -24.9), (34.4, -3.0), (-34.9, 5.0), (-24.6, -24.4)):
        with kit.at(x, p.ROAD + 0.034, z):
            lid(kit)


def drain(kit):
    kit.use("iron", (0.5, 0.5, 0.5))
    kit.box((-0.26, 0.0, -0.2), (0.26, 0.012, 0.2), 0.0, 0)
    kit.use("plain", (0.08, 0.08, 0.08))
    for i in range(6):
        x = -0.2 + i * 0.08
        kit.add([(x - 0.02, 0.014, 0.15), (x + 0.02, 0.014, 0.15), (x + 0.02, 0.014, -0.15), (x - 0.02, 0.014, -0.15)],
                [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])


def lid(kit):
    kit.use("iron", (0.55, 0.55, 0.55))
    kit.turned([(0.36, 0.0), (0.35, 0.012), (0.3, 0.014), (0.0, 0.014)], 16)
    kit.use("concrete", (0.6, 0.6, 0.58))
    kit.turned([(0.42, -0.004), (0.35, 0.006)], 16)


# --- lamps and posts ------------------------------------------------------------------------------

def lamp(kit, high=5.0, out=1.15):
    """A slender lamp of steel that leans over the street, towards positive z."""
    kit.density = 0.0
    kit.use("steel", (0.44, 0.52, 0.5))
    kit.turned([(0.1, -0.05), (0.1, 0.85), (0.085, 0.9), (0.055, 0.96), (0.042, high - 0.6)], 8)
    arc = [(0.0, high - 0.62, 0.0), (0.0, high - 0.24, 0.06), (0.0, high, 0.34), (0.0, high + 0.02, out - 0.2)]
    kit.tube(arc, 0.034, 6)
    with kit.at(0.0, high, out, tilt=4):
        kit.turned([(0.27, -0.09), (0.24, -0.02), (0.13, 0.05), (0.06, 0.13), (0.0, 0.14)], 10)
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        kit.turned([(0.0, -0.17), (0.12, -0.14), (0.2, -0.085)], 10)
    kit.use("plain", (0.3, 0.34, 0.33))
    kit.box((-0.05, 0.35, 0.088), (0.05, 0.7, 0.104), 0.0, 1)


def sign_post(kit, what, high=2.45, paint=(1, 1, 1), by="accent", round_=False):
    """A post with a sign that shows a picture to both sides."""
    kit.use("steel", STEEL)
    kit.tube([(0, 0, 0), (0, high + 0.3, 0)], 0.028, 5)
    for turn in (0, 180):
        with kit.at(0.0, high, 0.0, turn=turn):
            kit.use("plain", paint, by)
            if round_:
                shops._round(kit, 0.0, 0.0, 0.3, 0.034, 16)
            else:
                shops._flat(kit, -0.28, -0.28, 0.28, 0.28, 0.034)
            bus(kit, 0.19, 0.04) if what == "bus" else shops.picture(kit, what, 0.19, 0.04, shops.WARM)


def bus(kit, s, z):
    """The picture of a bus from the front."""
    kit.use("plain", shops.WARM)
    shops._shape(kit, [(-0.75 * s, -0.7 * s), (0.75 * s, -0.7 * s), (0.75 * s, 0.85 * s), (-0.75 * s, 0.85 * s)], z)
    for x in (-0.5, 0.5):
        shops._flat(kit, (x - 0.2) * s, -0.98 * s, (x + 0.2) * s, -0.7 * s, z)
    kit.use("plain", (1, 1, 1), "accent")
    shops._flat(kit, -0.58 * s, -0.02 * s, 0.58 * s, 0.6 * s, z + 0.005)
    for x in (-0.5, 0.5):
        shops._round(kit, x * s, -0.38 * s, 0.13 * s, z + 0.005, 8)


def shelter(kit):
    """A bus stop along x, open towards positive z: a roof on thin posts, walls
    of glass, a bench, a board with a plan of the lines."""
    wide, deep, high = 3.9, 1.35, 2.35
    kit.density = 0.0
    kit.use("steel", (1, 1, 1), "accent")
    for x in (-wide / 2, -wide / 6, wide / 6, wide / 2):
        kit.box((x - 0.035, 0.0, -deep / 2 - 0.035), (x + 0.035, high, -deep / 2 + 0.035), 0.0, 1)
    for x in (-wide / 2, wide / 2):
        kit.box((x - 0.035, 0.0, deep / 2 - 0.1), (x + 0.035, high, deep / 2 - 0.03), 0.0, 1)
    kit.box((-wide / 2 - 0.16, high, -deep / 2 - 0.16), (wide / 2 + 0.16, high + 0.14, deep / 2 + 0.2), 0.03, 0)
    kit.use("plain", WHITE)
    kit.box((-wide / 2 - 0.1, high - 0.02, -deep / 2 - 0.1), (wide / 2 + 0.1, high, deep / 2 + 0.14), 0.0, 0)
    kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
    kit.box((-0.6, high - 0.06, -0.06), (0.6, high - 0.02, 0.06), 0.0, 0)
    kit.use("steel", (0.55, 0.6, 0.6))
    for y in (0.22, high - 0.25):
        kit.box((-wide / 2, y - 0.02, -deep / 2 - 0.015), (wide / 2, y + 0.02, -deep / 2 + 0.015), 0.0, 0)
    # Of the glass one sees no more than the dots against birds.
    kit.use("plain", (0.86, 0.9, 0.88))
    for i in range(22):
        x = -wide / 2 + 0.14 + i * (wide - 0.28) / 21
        shops._flat(kit, x - 0.03, 1.3, x + 0.03, 1.36, -deep / 2 + 0.002)
    kit.use("timber", OAK)
    for z in (-0.36, -0.24, -0.12):
        kit.box((-1.25, 0.46, z - 0.045), (0.9, 0.5, z + 0.045), 0.0, 0)
    kit.use("steel", IRON)
    for x in (-1.0, 0.65):
        kit.box((x - 0.03, 0.0, -0.4), (x + 0.03, 0.46, -0.1), 0.0, 1)
    # The plan of the lines, and a poster with a picture at the side.
    kit.use("plain", WHITE)
    kit.box((0.75, 1.05, -deep / 2 + 0.03), (1.55, 1.9, -deep / 2 + 0.05), 0.0, 0)
    for k, (tone, path) in enumerate((((0.8, 0.3, 0.26), ((0.82, 1.2), (1.1, 1.45), (1.48, 1.5))),
                                      ((0.28, 0.48, 0.66), ((0.84, 1.75), (1.12, 1.45), (1.3, 1.12))),
                                      ((0.4, 0.6, 0.4), ((0.85, 1.5), (1.2, 1.72), (1.46, 1.74))))):
        kit.use("plain", tone)
        for a, c in zip(path, path[1:]):
            shops._bone(kit, a, c, 0.03, -deep / 2 + 0.056 + k * 0.002)
    for s, turn in ((1, -90), (1, 90)):
        with kit.at(s * (wide / 2 + (0.03 if turn > 0 else -0.03)), 0.0, 0.0, turn=turn):
            kit.use("plain", WHITE)
            shops._flat(kit, -0.5, 0.5, 0.42, 2.0, 0.01)
            kit.use("plain", (0.93, 0.72, 0.36))
            shops._flat(kit, -0.44, 0.56, 0.36, 1.94, 0.016)
            with kit.at(-0.04, 1.3, 0.0):
                shops.picture(kit, "ball", 0.34, 0.022, (0.25, 0.3, 0.34))


def phone_box(kit):
    """A telephone box of glass with a roof in the paint of the ground."""
    w, high = 0.45, 2.25
    kit.use("concrete", (0.7, 0.69, 0.65))
    kit.box((-w - 0.05, -0.05, -w - 0.05), (w + 0.05, 0.06, w + 0.05), 0.0, 0)
    kit.use("steel", (1, 1, 1), "accent")
    for x in (-w, w):
        for z in (-w, w):
            kit.box((x - 0.045, 0.06, z - 0.045), (x + 0.045, high, z + 0.045), 0.0, 1)
    kit.box((-w - 0.06, high, -w - 0.06), (w + 0.06, high + 0.26, w + 0.06), 0.03, 0)
    kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
    for turn in (0, 90, 180, 270):
        with kit.at(turn=turn):
            shops._flat(kit, -0.3, high + 0.06, 0.3, high + 0.2, w + 0.065)
    for turn in (0, 90, 180, 270):
        with kit.at(turn=turn):
            kit.use("steel", (1, 1, 1), "accent")
            for y in (0.06, 0.8, 1.5):
                kit.box((-w, y, w - 0.02), (w, y + (0.5 if y < 0.1 else 0.05), w + 0.02), 0.0, 0)
    kit.use("plain", (0.2, 0.22, 0.23))
    kit.box((-0.2, 1.0, -w + 0.04), (0.16, 1.62, -w + 0.2), 0.02, 1)
    kit.use("plain", (0.75, 0.76, 0.74))
    kit.box((-0.1, 1.08, -w + 0.2), (0.1, 1.3, -w + 0.215), 0.0, 1)
    kit.use("rubber")
    kit.tube([(-0.16, 1.5, -w + 0.24), (-0.17, 1.2, -w + 0.3), (-0.05, 1.02, -w + 0.22)], 0.014, 4)
    kit.box((-0.19, 1.3, -w + 0.2), (-0.13, 1.58, -w + 0.27), 0.0, 1)


def post_box(kit):
    """A yellow box for letters on a wall of its own."""
    kit.use("steel", (0.93, 0.72, 0.28))
    kit.box((-0.3, 0.5, -0.17), (0.3, 1.32, 0.17), 0.04, 1)
    kit.use("steel", (0.5, 0.52, 0.5))
    kit.box((-0.06, 0.0, -0.06), (0.06, 0.5, 0.06), 0.0, 1)
    kit.use("plain", (0.12, 0.12, 0.12))
    kit.box((-0.2, 1.12, 0.168), (0.2, 1.16, 0.178), 0.0, 0)
    kit.use("plain", shops.WARM)
    shops._flat(kit, -0.13, 0.72, 0.13, 0.98, 0.175)
    # The picture of a letter.
    kit.use("plain", (0.3, 0.32, 0.34))
    shops._flat(kit, -0.1, 0.77, 0.1, 0.92, 0.178)
    kit.use("plain", shops.WARM)
    shops._shape(kit, [(-0.09, 0.912), (0.0, 0.85), (0.09, 0.912)], 0.181)


def hydrant(kit):
    kit.use("steel", (0.7, 0.29, 0.23))
    kit.turned([(0.15, 0.0), (0.15, 0.05), (0.1, 0.08), (0.1, 0.56), (0.13, 0.58), (0.13, 0.63), (0.1, 0.72),
                (0.04, 0.79),
                (0.03, 0.85), (0.0, 0.85)], 10)
    for turn in (0, 90, -90):
        with kit.at(0.0, 0.44, 0.0, turn=turn):
            with kit.at(tilt=90):
                kit.turned([(0.06, 0.08), (0.06, 0.15), (0.075, 0.15), (0.075, 0.2), (0.0, 0.21)], 8)


def grate(kit):
    """An iron grate around the foot of a street tree, with a hoop against
    bicycles at both sides."""
    kit.density = 0.0
    kit.use("moss", (0.5, 0.42, 0.32))
    kit.turned([(0.55, 0.005), (0.0, 0.01)], 12)
    kit.use("iron", (0.52, 0.5, 0.47))
    for r in (0.3, 0.45, 0.6, 0.74):
        kit.turned([(r + 0.05, 0.02), (r - 0.03, 0.022)], 16)
    for i in range(12):
        with kit.at(turn=i * 30):
            kit.box((-0.02, 0.0, 0.26), (0.02, 0.026, 0.78), 0.0, 2)
    kit.use("steel", (0.36, 0.46, 0.43))
    for s in (-1, 1):
        kit.tube([(s * 0.86, 0.0, -0.34), (s * 0.86, 0.5, -0.34), (s * 0.86, 0.62, -0.2), (s * 0.86, 0.62, 0.2),
                  (s * 0.86, 0.5, 0.34), (s * 0.86, 0.0, 0.34)], 0.022, 5)


def bike_stand(kit, count=5, gap=0.72):
    """Hoops for bicycles in a row along x."""
    kit.use("steel", (0.6, 0.66, 0.66))
    for i in range(count):
        x = (i - (count - 1) / 2) * gap
        kit.tube([(x, 0.0, -0.36), (x, 0.66, -0.36), (x, 0.78, -0.24), (x, 0.78, 0.24), (x, 0.66, 0.36),
                  (x, 0.0, 0.36)],
                 0.022, 5)


def moped(kit, paint=(1, 1, 1), by="own"):
    """A motor scooter on its stand, along x, its front at positive x."""
    for x in (-0.6, 0.62):
        with kit.at(x, 0.22, 0.0, tilt=90):
            kit.use("rubber")
            kit.turned([(0.1, -0.05), (0.2, -0.05), (0.22, 0.0), (0.2, 0.05), (0.1, 0.05)], 12)
            kit.use("steel", (0.75, 0.76, 0.75))
            kit.turned([(0.0, 0.03), (0.1, 0.04), (0.1, -0.04), (0.0, -0.03)][::-1], 8)
    kit.use("plain", paint, by)
    # The shield before the legs, the board between, the round back.
    shield = [(0.62, 0.3), (0.4, 0.28), (0.3, 0.98), (0.38, 1.0)]
    kit.prism(shield[::-1], -0.22, 0.22, 0.02)
    kit.box((-0.2, 0.25, -0.18), (0.45, 0.3, 0.18), 0.015, 0)
    rows = []
    for x, low, top, half in ((-0.98, 0.42, 0.52, 0.03), (-0.9, 0.3, 0.64, 0.14), (-0.6, 0.24, 0.74, 0.22),
                              (-0.3, 0.25, 0.72, 0.19), (-0.12, 0.28, 0.6, 0.1)):
        rows.append([(x, low, half * 0.9), (x, (low + top) / 2, half), (x, top, half * 0.6), (x, top, -half * 0.6),
                     (x, (low + top) / 2, -half), (x, low, -half * 0.9)])
    kit.surface(rows)
    kit.surface([[(0.82, 0.34, 0.07), (0.82, 0.34, -0.07)], [(0.74, 0.5, 0.09), (0.74, 0.5, -0.09)],
                 [(0.5, 0.5, 0.09), (0.5, 0.5, -0.09)]])
    kit.use("canvas", (0.34, 0.24, 0.2))
    kit.box((-0.82, 0.74, -0.14), (-0.2, 0.83, 0.14), 0.03, 0)
    kit.use("steel", (0.75, 0.76, 0.75))
    kit.tube([(0.34, 0.95, 0.0), (0.3, 1.06, 0.0)], 0.03, 6)
    kit.tube([(0.2, 1.1, -0.32), (0.3, 1.08, -0.12), (0.3, 1.08, 0.12), (0.2, 1.1, 0.32)], 0.014, 4)
    for z in (-0.3, 0.3):
        kit.tube([(0.24, 1.1, z), (0.28, 1.3, z * 1.15)], 0.007, 3)
        with kit.at(0.28, 1.32, z * 1.15, turn=90):
            kit.turned([(0.0, -0.05), (0.06, 0.0), (0.0, 0.05)], 7, squash=(1.0, 0.3))
    with kit.at(0.36, 1.02, 0.0, turn=90, tilt=80):
        kit.turned([(0.05, -0.04), (0.08, 0.05), (0.0, 0.07)], 9)
    kit.use("iron")
    kit.tube([(-0.25, 0.25, 0.1), (-0.3, 0.0, 0.2)], 0.012, 4)


def table_tennis(kit):
    """A table of concrete for table tennis, its net of steel, with two bats
    somebody left on it. 2.74 by 1.52 metres, its length along x."""
    with kit.light(20.0):
        kit.use("concrete", (0.5, 0.62, 0.58))
        kit.box((-1.37, 0.68, -0.76), (1.37, 0.76, 0.76), 0.02, 0)
    kit.use("concrete", (0.78, 0.76, 0.71))
    for x in (-0.8, 0.8):
        kit.prism([(x - 0.16, 0.0), (x + 0.16, 0.0), (x + 0.11, 0.68), (x - 0.11, 0.68)], -0.5, 0.5, 0.015)
    kit.use("plain", (0.93, 0.92, 0.87))
    for z0, z1 in ((-0.75, -0.72), (0.72, 0.75), (-0.012, 0.012)):
        kit.box((-1.36, 0.76, z0), (1.36, 0.763, z1), 0.0, 0)
    for x0, x1 in ((-1.36, -1.33), (1.33, 1.36)):
        kit.box((x0, 0.76, -0.75), (x1, 0.763, 0.75), 0.0, 2)
    kit.use("steel", (0.6, 0.63, 0.63))
    kit.box((-0.008, 0.76, -0.8), (0.008, 0.92, 0.8), 0.0, 2)
    for x, z, turn, tone in ((-0.9, 0.28, 30, (0.74, 0.24, 0.2)), (0.95, -0.3, 200, (0.2, 0.22, 0.24))):
        with kit.at(x, 0.765, z, turn=turn):
            kit.use("plain", tone)
            kit.turned([(0.08, 0.0), (0.08, 0.016), (0.0, 0.016)], 10)
            kit.use("timber", (0.78, 0.6, 0.4))
            kit.box((-0.015, 0.0, 0.07), (0.015, 0.02, 0.18), 0.0, 2)
    kit.use("plain", (0.96, 0.95, 0.9))
    with kit.at(-0.6, 0.782, 0.1):
        kit.turned([(0.0, -0.02), (0.02, 0.0), (0.0, 0.02)], 6)


def bin_(kit, paint=GREEN):
    """A litter bin on a post, filled to the brim."""
    kit.use("steel", IRON)
    kit.tube([(0, 0, -0.2), (0, 1.0, -0.2)], 0.025, 5)
    kit.use("sheet", paint, size=0.6)
    kit.turned([(0.0, 0.42), (0.16, 0.42), (0.21, 0.9), (0.18, 0.9), (0.17, 0.82), (0.0, 0.82)], 10)
    for x, z, tone in ((0.05, 0.04, (0.92, 0.9, 0.84)), (-0.08, 0.05, (0.8, 0.5, 0.3)), (0.0, -0.08, (0.6, 0.7, 0.72))):
        kit.use("plain", tone)
        with kit.at(x, 0.84, z, turn=x * 900, tilt=24):
            kit.box((-0.06, -0.03, -0.05), (0.06, 0.07, 0.05), 0.0, 1)


# --- the playground -------------------------------------------------------------------------------

def playground(kit):
    """A slide, swings, a sand pit and two animals on springs, between
    x -5.2 and 5.2, about 4 metres deep."""
    kit.density = 0.0
    yellow, blue, red = (0.88, 0.7, 0.32), (0.36, 0.52, 0.62), (0.74, 0.36, 0.29)
    # Swings: two A-frames, a bar, two seats, one of them in motion.
    with kit.at(-3.1, 0.0, -1.0):
        kit.use("steel", blue)
        for x in (-1.5, 1.5):
            for z in (-0.75, 0.75):
                kit.tube([(x, 0.0, z), (x, 2.25, 0.0)], 0.035, 6)
        kit.tube([(-1.6, 2.25, 0.0), (1.6, 2.25, 0.0)], 0.035, 6)
        for x, lean in ((-0.7, 0.0), (0.7, 0.38)):
            y = 2.25 - 1.75 * math.cos(lean)
            z = 1.75 * math.sin(lean)
            kit.use("iron", (0.7, 0.7, 0.68))
            for s in (-0.22, 0.22):
                kit.tube([(x + s, 2.25, 0.0), (x + s, y, z)], 0.007, 3)
            kit.use("rubber", (1.4, 1.4, 1.4))
            kit.box((x - 0.25, y - 0.03, z - 0.09), (x + 0.25, y, z + 0.09), 0.0, 0)
    # The slide with its ladder.
    with kit.at(2.6, 0.0, -1.1):
        kit.use("steel", red)
        for z in (-0.28, 0.28):
            kit.tube([(-1.5, 0.0, z), (-1.0, 1.75, z), (-0.95, 2.35, z), (-0.45, 2.35, z), (-0.35, 1.9, z)], 0.026, 5)
            kit.tube([(-0.45, 0.0, z), (-0.45, 1.75, z)], 0.026, 5)
        for i in range(5):
            t = (i + 0.7) / 5.4
            kit.box((-1.5 + 0.5 * t - 0.05, 1.75 * t - 0.015, -0.28), (-1.5 + 0.5 * t + 0.05, 1.75 * t + 0.015, 0.28),
                    0.0, 2)
        kit.use("timber", OAK)
        kit.box((-1.05, 1.72, -0.3), (-0.35, 1.77, 0.3), 0.0, 0)
        kit.use("steel", (0.84, 0.86, 0.86))
        line = [(-0.4, 1.76), (0.1, 1.5), (1.3, 0.55), (1.75, 0.34), (2.15, 0.32)]
        rows = [[(x, y + h, z) for x, y in line] for z, h in ((0.3, 0.16), (0.26, 0.0), (-0.26, 0.0), (-0.3, 0.16))]
        kit.surface(rows)
        kit.use("steel", yellow)
        kit.surface([[(x, y - 0.02, z) for x, y in line] for z in (-0.3, 0.3)])
        for z, flip in ((0.305, False), (-0.305, True)):
            kit.surface([[(x, y - 0.03, z) for x, y in line], [(x, y + 0.17, z) for x, y in line]], flip=flip)
        kit.use("steel", red)
        kit.tube([(1.75, 0.0, 0.0), (1.75, 0.32, 0.0)], 0.03, 5)
    # The sand pit, its frame to sit on, with a bucket and cakes of sand.
    with kit.at(0.2, 0.0, 0.95):
        kit.use("timber", OAK)
        for x0, z0, x1, z1 in ((-1.5, 0.85, 1.5, 1.07), (-1.5, -1.07, 1.5, -0.85), (-1.5, -0.85, -1.28, 0.85),
                               (1.28, -0.85, 1.5, 0.85)):
            kit.box((x0, 0.0, z0), (x1, 0.26, z1), 0.015)
        kit.use("plaster", (0.95, 0.84, 0.62))
        rng = kit.rng
        n = 7
        rows = [[(-1.28 + 2.56 * j / n, 0.14 + 0.05 * float(rng.random()) * (0 < j < n) * (0 < i < n),
                  0.85 - 1.7 * i / n)
                 for j in range(n + 1)] for i in range(n + 1)]
        kit.surface(rows)
        for x, z in ((-0.5, 0.2), (-0.2, 0.35), (-0.45, 0.52)):
            with kit.at(x, 0.15, z):
                kit.turned([(0.1, 0.0), (0.075, 0.12), (0.0, 0.12)], 7)
        with kit.at(0.5, 0.17, 0.1, turn=20, tilt=8):
            kit.use("plain", red)
            kit.turned([(0.07, 0.0), (0.1, 0.16), (0.085, 0.16), (0.06, 0.03), (0.0, 0.03)], 8)
        kit.use("plain", yellow)
        kit.box((0.72, 0.18, 0.3), (0.95, 0.2, 0.38), 0.0, 0)
    # A duck and a horse on springs.
    for x, z, turn, tone, duck in ((-4.3, 1.15, 25, yellow, True), (4.1, 1.05, -30, blue, False)):
        with kit.at(x, 0.0, z, turn=turn):
            kit.use("iron", (0.6, 0.6, 0.6))
            kit.turned([(0.1, 0.0), (0.12, 0.05), (0.09, 0.1), (0.12, 0.16), (0.09, 0.22), (0.12, 0.28), (0.09, 0.34)],
                       8)
            kit.use("plain", tone)
            if duck:
                shape = [(-0.5, 0.42), (0.3, 0.36), (0.46, 0.55), (0.34, 0.74), (0.42, 0.98), (0.24, 1.1), (0.08, 0.98),
                         (0.08, 0.74), (-0.34, 0.7)]
            else:
                shape = [(-0.4, 0.36), (0.32, 0.36), (0.38, 0.66), (0.62, 0.74), (0.6, 0.9), (0.38, 1.08), (0.2, 1.0),
                         (0.12, 0.74), (-0.42, 0.72), (-0.54, 0.56)]
            kit.prism(shape, -0.07, 0.07, 0.02)
            kit.use("plain", (0.9, 0.88, 0.82))
            kit.box((-0.3, 0.7, -0.16), (0.06, 0.74, 0.16), 0.0, 0)
            kit.use("steel", red)
            kit.tube([(0.16, 0.84, -0.2), (0.16, 0.84, 0.2)], 0.016, 5)


# --- the corner with the kiosk -------------------------------------------------------------------

def kiosk(kit):
    """A kiosk with eight sides and a roof like a hat: newspapers, magazines
    and ice, its counter towards positive z. Two metres and a half across."""
    sides, r, high = 8, 1.28, 2.25
    kit.density = 0.0
    half = r * math.tan(math.pi / sides)
    kit.use("concrete", (0.7, 0.68, 0.64))
    with kit.at(turn=22.5):
        kit.turned([(1.52, 0.0), (1.52, 0.1), (0.0, 0.1)], sides)
    rng = np.random.default_rng(12)
    for i in range(sides):
        with kit.at(turn=i * 45.0):
            with kit.at(0.0, 0.1, r):
                with kit.light(16.0):
                    kit.use("plain", (1, 1, 1), "accent")
                    shops._flat(kit, -half, 0.0, half, 0.86, 0.0)
                kit.use("plain", (0.84, 0.84, 0.84), "accent")
                for k in range(1, 5):
                    x = -half + 2 * half * k / 5
                    shops._flat(kit, x - 0.012, 0.08, x + 0.012, 0.8, 0.002)
                for x0, x1 in ((-half, -half + 0.07), (half - 0.07, half)):
                    kit.box((x0, 0.0, -0.05), (x1, high, 0.035), 0.0, 1)
                kit.box((-half, 0.8, -0.05), (half, 0.88, 0.05), 0.0, 0)
                kit.use("timber", WHITE)
                kit.box((-half + 0.07, high - 0.3, -0.05), (half - 0.07, high, 0.02), 0.0, 0)
                if i in (0, 1, 7):
                    # Open: papers and sweets before the light inside.
                    b.pane(kit, -half + 0.07, 0.88, half - 0.07, high - 0.3, -0.5)
                    kit.use("timber", OAK)
                    kit.box((-half + 0.02, 0.86, -0.1), (half - 0.02, 0.91, 0.3 if i == 0 else 0.16), 0.0, 0)
                    for k in range(3):
                        x = -half + 0.2 + k * (half * 2 - 0.4) / 2
                        kit.use("plain", (0.93, 0.91, 0.85)).shade(0.05)
                        kit.box((x - 0.12, 0.91, -0.06), (x + 0.12, 0.95 + 0.03 * k, 0.1 if i else 0.22), 0.0, 0)
                        kit.use("plain", (0.35, 0.36, 0.37))
                        for y in (0.0, 0.05):
                            kit.box((x - 0.09, 0.952 + 0.03 * k, -0.02 + y), (x + 0.07, 0.954 + 0.03 * k, 0.0 + y), 0.0,
                                    0)
                    for k in range(5):
                        # Glasses with sweets on a board above.
                        kit.use("plain", [(0.86, 0.4, 0.36), (0.94, 0.76, 0.36), (0.5, 0.68, 0.5), (0.9, 0.6, 0.7),
                                          (0.5, 0.64, 0.78)][k])
                        x = -half + 0.16 + k * (half * 2 - 0.32) / 4
                        kit.box((x - 0.05, 1.5, -0.4), (x + 0.05, 1.68, -0.3), 0.0, 1)
                    kit.use("timber", OAK)
                    kit.box((-half + 0.07, 1.47, -0.44), (half - 0.07, 1.5, -0.24), 0.0, 0)
                else:
                    # Closed: magazines in rows on a rack.
                    kit.use("plain", (0.52, 0.42, 0.33))
                    shops._flat(kit, -half + 0.07, 0.88, half - 0.07, high - 0.3, -0.02)
                    for row in range(3):
                        for k in range(3):
                            tone = [(0.84, 0.42, 0.34), (0.92, 0.76, 0.42), (0.42, 0.58, 0.68), (0.94, 0.92, 0.86),
                                    (0.5, 0.66, 0.52), (0.72, 0.5, 0.62)][int(rng.integers(6))]
                            x = -half + 0.24 + k * (half * 2 - 0.48) / 2
                            y = 0.93 + row * 0.35
                            kit.use("plain", tone)
                            shops._flat(kit, x - 0.11, y, x + 0.11, y + 0.3, -0.01)
                            kit.use("plain", [(0.95, 0.93, 0.86), (0.3, 0.3, 0.32)][int(rng.integers(2))])
                            if rng.random() < 0.5:
                                shops._round(kit, x, y + 0.13, 0.06, -0.006, 7)
                            else:
                                shops._flat(kit, x - 0.07, y + 0.05, x + 0.07, y + 0.17, -0.006)
                            shops._flat(kit, x - 0.08, y + 0.235, x + 0.05, y + 0.265, -0.006)
    # The roof: a flat brim with a hem of cloth, and a hat of zinc on it.
    with kit.at(turn=22.5):
        kit.use("plain", WHITE)
        kit.turned([(1.28, high + 0.08), (1.86, high + 0.14)], sides)
        kit.use("plain", (1, 1, 1), "accent")
        kit.turned([(1.86, high + 0.14), (1.88, high + 0.34), (1.8, high + 0.38)], sides)
        kit.use("steel", (0.5, 0.58, 0.56))
        kit.turned([(1.8, high + 0.38), (1.1, high + 0.56), (0.62, high + 0.86), (0.5, high + 1.02), (0.5, high + 1.2)],
                   sides)
        kit.use("plain", (1, 1, 1), "accent")
        kit.turned([(0.62, high + 1.2), (0.56, high + 1.28), (0.24, high + 1.5), (0.06, high + 1.62),
                    (0.05, high + 1.8),
                    (0.09, high + 1.87), (0.0, high + 1.96)], sides)
    for i in range(sides):
        with kit.at(0.0, high + 0.24, 0.0, turn=i * 45.0):
            # Small pictures all round the brim.
            with kit.at(0.0, 0.0, 1.87 * math.cos(math.pi / 8) + 0.012):
                if i % 2 == 0:
                    shops.picture(kit, ["book", "flower", "cup", "ball"][i // 2], 0.085, 0.004, shops.WARM)
    for turn in (-32, 32):
        with kit.at(turn=turn):
            kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
            with kit.at(0.0, high + 0.06, 1.5):
                kit.turned([(0.0, -0.09), (0.07, -0.05), (0.07, 0.02), (0.0, 0.05)], 7)
    # Papers on a stand, and a flag of ice cream as tall as a child.
    with kit.at(1.75, 0.0, 1.05, turn=28):
        kit.use("steel", IRON)
        for x in (-0.3, 0.3):
            kit.tube([(x, 0.0, 0.14), (x, 1.15, -0.1)], 0.014, 4)
            kit.tube([(x, 0.0, -0.3), (x, 1.15, -0.1)], 0.014, 4)
        for row in range(3):
            y = 0.25 + row * 0.33
            for x in (-0.15, 0.15):
                kit.use("plain", (0.93, 0.91, 0.85)).shade(0.06)
                with kit.at(x, y, 0.13 - row * 0.065, tilt=-12):
                    kit.box((-0.13, 0.0, -0.02), (0.13, 0.28, 0.01), 0.0, 1)
                    kit.use("plain", (0.34, 0.35, 0.37))
                    shops._flat(kit, -0.1, 0.2, 0.1, 0.24, 0.012)
                    kit.use("plain", (0.62, 0.66, 0.68))
                    shops._flat(kit, -0.1, 0.06, 0.02, 0.17, 0.012)
    with kit.at(-1.85, 0.0, 1.0, turn=-24):
        kit.use("plain", (0.9, 0.72, 0.45))
        kit.turned([(0.0, 0.18), (0.16, 0.78), (0.19, 0.8), (0.0, 0.84)], 9)
        for k, tone in enumerate(((0.95, 0.9, 0.78), (0.9, 0.6, 0.64), (0.6, 0.42, 0.32))):
            kit.use("plain", tone)
            with kit.at((k - 1) * 0.09 * (k != 2), 0.93 + (k == 2) * 0.16, 0.02 * k):
                kit.turned([(0.0, -0.13), (0.13, -0.04), (0.12, 0.06), (0.0, 0.14)], 8)
        kit.use("iron")
        kit.turned([(0.22, 0.0), (0.2, 0.05), (0.03, 0.06), (0.03, 0.3)], 9)


def fountain(kit):
    """A round basin of stone with a bowl in its middle, from which water
    runs: what one meets at."""
    with kit.light(8.0):
        kit.use("concrete", (0.86, 0.83, 0.76))
        kit.turned([(1.95, 0.0), (1.95, 0.12), (1.7, 0.16), (1.66, 0.5), (1.78, 0.56), (1.78, 0.64), (1.46, 0.64),
                    (1.44, 0.4)], 20)
    kit.use("plain", (0.35, 0.52, 0.53))
    kit.turned([(1.45, 0.47), (0.0, 0.48)], 20)
    kit.use("concrete", (0.8, 0.77, 0.7))
    kit.turned([(0.34, 0.4), (0.3, 0.62), (0.17, 0.74), (0.15, 1.2), (0.28, 1.32), (0.74, 1.5), (0.78, 1.57),
                (0.7, 1.58),
                (0.2, 1.46), (0.13, 1.7), (0.2, 1.84), (0.08, 1.96), (0.0, 1.98)], 14)
    kit.use("plain", (0.5, 0.68, 0.68))
    kit.turned([(0.68, 1.55), (0.16, 1.56)], 14)
    kit.use("plain", (0.82, 0.9, 0.9))
    for i in range(6):
        a = i * math.pi / 3 + 0.3
        x, z = math.sin(a), math.cos(a)
        path = [(x * r, y, z * r) for r, y in ((0.76, 1.58), (0.86, 1.45), (0.93, 1.05), (0.96, 0.48))]
        kit.tube(path, 0.018, 4, caps=False)
    for i in range(3):
        a = i * 2.1 + 0.5
        path = [(math.sin(a) * r, y, math.cos(a) * r) for r,
                y in ((0.05, 1.95), (0.16, 2.1), (0.3, 1.95), (0.38, 1.58))]
        kit.tube(path, 0.012, 3, caps=False)


def hedge_around(kit, a, c, z0, z1, gap=None):
    """A low hedge along the far edge of a lawn, with an opening."""
    spans = [(a, c)] if gap is None else [(a, gap[0]), (gap[1], c)]
    for x0, x1 in spans:
        with kit.at(0.0, 0.0, z0):
            homes.hedge(kit, x0, x1, 0.78, 0.5, 0.42)
    del z1


# --- what only some grounds have ----------------------------------------------------------------------

def strings_of_light(kit):
    """Poles with bulbs on strings between them over the corner with the
    kiosk, tables to stand at and stools, around the origin."""
    kit.density = 0.0
    poles = [(-4.9, 1.5), (-4.5, -1.9), (4.5, -1.9), (4.9, 1.5)]
    for x, z in poles:
        kit.use("timber", (0.62, 0.48, 0.36))
        kit.tube([(x, 0.0, z), (x, 3.55, z)], 0.05, 6)
        kit.use("plaster", (0.7, 0.45, 0.34))
        with kit.at(x, 0.0, z):
            kit.turned([(0.24, 0.0), (0.3, 0.42), (0.0, 0.4)], 8)
            with kit.at(0.0, 0.5, 0.0):
                homes.bush(kit, 0.34, homes.ROSES[1], 9)
    tones = [(1.0, 0.95, 0.85), (1.0, 0.8, 0.6), (1.0, 0.95, 0.85), (1.0, 0.72, 0.6)]
    ends = [(poles[0], poles[1]), (poles[3], poles[2]), (poles[1], (0.0, 0.0)), (poles[2], (0.0, 0.0)),
            (poles[0], (0.0, 0.0)), (poles[3], (0.0, 0.0)), (poles[1], poles[2])]
    for k, (a, c) in enumerate(ends):
        top = 3.45 if c != (0.0, 0.0) else 4.1
        count = 9
        line = []
        for i in range(count + 1):
            t = i / count
            line.append((a[0] + (c[0] - a[0]) * t, 3.45 + (top - 3.45) * t - 0.42 * 4 * t * (1 - t),
                         a[1] + (c[1] - a[1]) * t))
        kit.use("rubber")
        kit.tube(line, 0.009, 3, caps=False)
        for i, q in enumerate(line[1:-1]):
            kit.use("plain", tones[(i + k) % 4], by="lamp")
            with kit.at(q[0], q[1] - 0.07, q[2]):
                kit.turned([(0.0, -0.06), (0.05, -0.01), (0.03, 0.05)], 6)
    for x, z in ((-3.4, 0.9), (3.5, 0.7)):
        with kit.at(x, 0.0, z):
            kit.use("iron")
            kit.turned([(0.26, 0.0), (0.24, 0.03), (0.035, 0.08), (0.03, 1.02)], 9)
            kit.use("plain", WHITE)
            kit.turned([(0.0, 1.02), (0.36, 1.03), (0.37, 1.06), (0.0, 1.07)], 14)
            for i, tone in enumerate(((0.94, 0.94, 0.9), (0.9, 0.66, 0.3))):
                kit.use("plain", tone)
                with kit.at(0.14 - 0.26 * i, 1.07, 0.06 - 0.1 * i):
                    kit.turned([(0.035, 0.0), (0.042, 0.13), (0.0, 0.11)], 7)
            for turn in (20, 130, 250):
                a = math.radians(turn)
                with kit.at(math.sin(a) * 0.72, 0.0, math.cos(a) * 0.72):
                    kit.use("steel", IRON)
                    kit.turned([(0.19, 0.0), (0.17, 0.02), (0.022, 0.05), (0.022, 0.72)], 8)
                    kit.use("canvas", (1, 1, 1), "accent")
                    kit.turned([(0.17, 0.7), (0.18, 0.74), (0.16, 0.79), (0.0, 0.8)], 9)


def market_stand(kit):
    """A stall of a market under striped cloth, with fruit in crates, along x."""
    wide, deep = 3.3, 1.6
    kit.density = 0.0
    kit.use("timber", OAK)
    for x in (-wide / 2, wide / 2):
        for z, h in ((-deep / 2, 2.15), (deep / 2, 2.45)):
            kit.tube([(x, 0.0, z), (x, h, z)], 0.032, 5)
    kit.box((-wide / 2 - 0.05, 0.72, -0.35), (wide / 2 + 0.05, 0.78, deep / 2 - 0.05), 0.0, 0)
    kit.use("canvas", (0.5, 0.58, 0.48))
    kit.box((-wide / 2, 0.14, deep / 2 - 0.1), (wide / 2, 0.72, deep / 2 - 0.08), 0.0, 0)
    count = 11
    for i in range(count):
        a, c = -wide / 2 - 0.16 + (wide + 0.32) * i / count, -wide / 2 - 0.16 + (wide + 0.32) * (i + 1) / count
        kit.use("canvas", (1, 1, 1) if i % 2 == 0 else shops.AWNING, "accent" if i % 2 == 0 else "own")
        rows = [[(a, 2.2, deep / 2 + 0.42), (c, 2.2, deep / 2 + 0.42)],
                [(a, 2.4, deep / 2 + 0.42), (c, 2.4, deep / 2 + 0.42)],
                [(a, 2.62, 0.1), (c, 2.62, 0.1)], [(a, 2.16, -deep / 2 - 0.2), (c, 2.16, -deep / 2 - 0.2)]]
        kit.surface(rows)
        kit.surface([[(q[0], q[1] - 0.012, q[2]) for q in r] for r in rows], flip=True)
    rng = np.random.default_rng(5)
    for j, z in enumerate((0.45, 0.0)):
        for i in range(5):
            with kit.at(-wide / 2 + 0.37 + i * 0.64, 0.8 + 0.18 * j, z):
                shops.fruit_crate(kit, rng, shops.FRUIT[(i * 2 + j * 3) % len(shops.FRUIT)], 16)
    for x, z, turn in ((-1.35, deep / 2 + 0.35, 6), (-0.7, deep / 2 + 0.38, -8), (1.3, deep / 2 + 0.36, 12)):
        with kit.at(x, 0.02, z, turn=turn):
            shops.fruit_crate(kit, rng, None, 22)
    # A pair of scales, paper bags on a string.
    with kit.at(1.25, 0.78, -0.2):
        kit.use("steel", (0.75, 0.78, 0.78))
        kit.box((-0.16, 0.0, -0.13), (0.16, 0.16, 0.13), 0.0, 0)
        kit.turned([(0.03, 0.16), (0.03, 0.24), (0.18, 0.27), (0.0, 0.26)], 9)
    kit.use("canvas", (0.86, 0.74, 0.55))
    for i in range(4):
        x = -1.1 + i * 0.16
        kit.box((x, 1.85, deep / 2 - 0.02), (x + 0.12, 2.12, deep / 2 + 0.0), 0.0, 1)


def flower_cart(kit):
    """A barrow with buckets of flowers and a small roof."""
    import cargo
    kit.density = 0.0
    kit.use("timber", (0.42, 0.52, 0.45))
    kit.box((-0.85, 0.62, -0.42), (0.85, 0.68, 0.42), 0.0, 0)
    kit.box((-0.85, 0.68, 0.38), (0.85, 0.84, 0.42), 0.0, 0)
    kit.box((-0.85, 0.68, -0.42), (0.85, 1.0, -0.38), 0.0, 0)
    for s in (-1, 1):
        cargo.wheel(kit, (0.35, 0.36, s * 0.5), 0.36, 8)
    kit.use("timber", OAK)
    for z in (-0.3, 0.3):
        kit.beam((-0.8, 0.64, z), (-1.5, 0.82, z), 0.045, 0.045, 0.0)
    kit.box((-0.75, 0.0, -0.04), (-0.68, 0.62, 0.04), 0.0, 1)
    rng = np.random.default_rng(8)
    for i in range(7):
        shops.bucket(kit, -0.7 + i * 0.235, 0.7 + (0.16 if i % 2 else 0.0), 0.16 - 0.3 * (i % 2), rng, 0.95)
    for x, z in ((-0.5, 0.75), (0.05, 0.85), (0.9, 0.72), (1.25, 0.3)):
        shops.bucket(kit, x, 0.02, z, rng, 1.15)


def station_clock(kit):
    """A large clock with two dials on a post, as they stand before stations."""
    kit.density = 0.0
    kit.use("steel", (0.3, 0.38, 0.42))
    kit.turned([(0.2, 0.0), (0.2, 0.16), (0.12, 0.24), (0.075, 0.3), (0.06, 3.0), (0.09, 3.04), (0.06, 3.1),
                (0.06, 3.2)],
               9)
    with kit.at(0.0, 3.78, 0.0):
        with kit.at(tilt=90):
            kit.turned([(0.0, -0.13), (0.56, -0.13), (0.62, -0.08), (0.62, 0.08), (0.56, 0.13), (0.0, 0.13)], 22)
        for turn in (0, 180):
            with kit.at(turn=turn):
                # A ring of light around the dial.
                kit.use("plain", (1.0, 0.97, 0.9), by="lamp")
                shops._round(kit, 0.0, 0.0, 0.575, 0.134, 22, 0.53)
                kit.use("plain", (1.0, 0.98, 0.93))
                shops._round(kit, 0.0, 0.0, 0.53, 0.136, 22)
                kit.use("plain", (0.12, 0.13, 0.15))
                for i in range(12):
                    a = i * math.pi / 6
                    long = 0.14 if i % 3 == 0 else 0.07
                    shops._bone(kit, (math.sin(a) * (0.5 - long), math.cos(a) * (0.5 - long)),
                                (math.sin(a) * 0.5, math.cos(a) * 0.5), 0.045 if i % 3 == 0 else 0.022, 0.14)
                for a, long, w in ((math.radians(305), 0.28, 0.05), (math.radians(60), 0.42, 0.034)):
                    shops._bone(kit, (-math.sin(a) * 0.08, -math.cos(a) * 0.08),
                                (math.sin(a) * long, math.cos(a) * long), w,
                                0.144)
                kit.use("plain", (0.76, 0.22, 0.18))
                shops._round(kit, 0.0, 0.0, 0.045, 0.148, 8)


def pillar(kit):
    """A round pillar for posters, each of them a picture."""
    kit.density = 0.0
    kit.use("concrete", (0.76, 0.74, 0.69))
    kit.turned([(0.68, 0.0), (0.68, 0.32), (0.6, 0.36), (0.6, 2.75), (0.72, 2.8), (0.74, 2.95), (0.6, 3.02)], 18)
    kit.use("steel", (0.42, 0.54, 0.51))
    kit.turned([(0.74, 2.95), (0.5, 3.2), (0.14, 3.34), (0.06, 3.5), (0.0, 3.56)], 18)
    sheets = [((0.92, 0.76, 0.42), "ball", (0.25, 0.3, 0.36)), ((0.4, 0.56, 0.62), "dress", shops.WARM),
              ((0.9, 0.88, 0.8), "bike", (0.72, 0.3, 0.26)), ((0.72, 0.36, 0.3), "book", shops.WARM),
              ((0.5, 0.64, 0.5), "flower", shops.WARM)]
    step = 2 * math.pi / len(sheets)
    for i, (back, what, front) in enumerate(sheets):
        a0, a1 = i * step + 0.05, (i + 1) * step - 0.05
        low, top = 0.55 + 0.14 * (i % 2), 2.5 - 0.1 * (i % 3)
        ring = np.linspace(a0, a1, 6)
        kit.use("plain", back)
        kit.surface([[(math.sin(a) * 0.607, y, math.cos(a) * 0.607) for a in ring] for y in (low, top)])
        with kit.at(0.0, (low + top) / 2 + 0.1, 0.0, turn=math.degrees((a0 + a1) / 2)):
            shops.picture(kit, what, 0.25, 0.63, front)


def taxi_light(kit):
    """The lit box on the roof of a taxi, seen from the foot of the car."""
    kit.density = 0.0
    kit.use("plain", (1.0, 0.86, 0.5), by="lamp")
    kit.prism([(-0.1, 1.42), (0.1, 1.42), (0.07, 1.58), (-0.07, 1.58)], -0.26, 0.26, 0.0)

