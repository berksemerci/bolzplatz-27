# SPDX-License-Identifier: GPL-2.0-or-later
"""What lies flat in the works yard: cast concrete around the cage, setts in
the lane, the narrow track with its turntable, kerbs, drains. Imported by
works_together.py."""
import math

import numpy as np

import ashore
import works_plan as p


## The concrete has greyed over the years, the cinders are dark.
TONES = {"cast": (0.84, 0.83, 0.8), "clinker": (0.94, 0.88, 0.84)}


def ground(kit):
    """The yard, the street on the near side and the land as far as one can
    see."""
    x0, x1, z0, z1 = p.LIT
    # The first chart: weeds look their light up there.
    here = ashore._chart(kit, x1 - x0, z1 - z0, 11.5)
    origin = (x0, z1)

    def lay(a, c, d, e, layer, **more):
        if c - a > 0.01 and e - d > 0.01:
            more.setdefault("paint", TONES.get(layer, (1, 1, 1)))
            ashore._piece(kit, here, origin, (a, c, d, e), layer, **more)

    X, Z = p.CAGE_X - 0.3, p.CAGE_Z - 0.3
    s0, s1 = p.SETTS
    apron = p.FRONT + 0.05
    # Behind the far fence: concrete where things are stored, setts around the
    # track and in the lane, clinker along the doors.
    lay(x0, -31.0, s1, -Z, "gravel")
    lay(-31.0, 31.0, s1, -Z, "cast", waves=0.006)
    lay(31.0, x1, s1, -Z, "gravel")
    lay(x0, x1, s0, s1, "setts", cell=1.6)
    lay(x0, x1, apron, s0, "clinker", turned=True)
    # Under the halls, and the lanes between them.
    lay(x0, p.LANE[0], z0, apron, "cast", cell=4.0)
    lay(*p.LANE, z0, apron, "setts")
    lay(p.LANE[1], p.CORNER[0], z0, apron, "cast", cell=4.0, waves=0.0)
    lay(*p.CORNER, z0, apron, "cast", waves=0.006)
    lay(p.CORNER[1], x1, z0, apron, "cast", cell=4.0)
    # Both ends: a road of setts to the gate at the left, a hard standing at
    # the right.
    for s in (-1, 1):
        def span(u, v):
            return sorted((s * u, s * v))
        lay(*span(X, 31.0), -Z, Z, "cast", waves=0.006)
        if s < 0:
            lay(*span(31.0, x1), -4.6, 3.4, "setts", turned=True)
            lay(*span(31.0, x1), -Z, -4.6, "gravel")
            lay(*span(31.0, x1), 3.4, Z, "gravel")
        else:
            lay(*span(31.0, x1), -Z, Z, "cast", waves=0.006)
    lay(-31.0, 31.0, Z, 15.6, "cast", waves=0.006)
    for s in (-1, 1):
        a, c = sorted((s * 31.0, s * x1))
        lay(a, c, Z, z1, "gravel")
    grass = dict(cell=1.3, high=lambda x, z: 0.04 * min(1.0, (z - 15.6) * 2.0))
    lay(-31.0, 31.0, 15.6, z1, "lawn", **grass)
    # The street behind the near wall.
    street = ashore._chart(kit, 200.0, 14.0, 4.0)
    for a, c, layer, y in ((z1, 21.6, "flags", 0.02), (21.6, 29.6, "asphalt", -0.1), (29.6, 33.4, "flags", 0.02)):
        ashore._piece(kit, street, (-100.0, 33.4), (-100.0, 100.0, a, c), layer, cell=4.0, y=y)
    # The works behind, and fields further away.
    for a, c, d, e, layer, dense in ((-110.0, 110.0, -96.0, z0, "gravel", 1.6), (-110.0, x0, z0, z1, "gravel", 1.5),
                                     (x1, 110.0, z0, z1, "gravel", 1.5), (-420.0, 420.0, -420.0, -96.0, "lawn", 0.25),
                                     (-420.0, 420.0, 33.4, 420.0, "lawn", 0.25),
                                     (-420.0, -110.0, -96.0, 33.4, "lawn", 0.25),
                                     (110.0, 420.0, -96.0, 33.4, "lawn", 0.25),
                                     (-110.0, -100.0, z1, 33.4, "gravel", 0.5), (100.0, 110.0, z1, 33.4, "gravel",
                                                                                 0.5)):
        far = ashore._chart(kit, c - a, e - d, dense)
        ashore._piece(kit, far, (a, e), (a, c, d, e), layer, cell=8.0 if dense > 1.0 else 60.0, y=-0.05)


# --- rails --------------------------------------------------------------------------------

def _rail(kit, a, c, sunk=True):
    """A rail from a to c, both (x, z), flush with the setts."""
    a, c = np.asarray(a, dtype=float), np.asarray(c, dtype=float)
    long = float(np.linalg.norm(c - a))
    turn = -math.degrees(math.atan2(c[1] - a[1], c[0] - a[0]))
    count = max(1, round(long / 8.0))
    for i in range(count):
        m = a + (c - a) * (i + 0.5) / count
        with kit.at(m[0], 0.0, m[1], turn=turn):
            half = long / count / 2
            kit.use("iron", (1.0, 0.97, 0.93))
            kit.box((-half + 0.006, -0.08, -0.026), (half - 0.006, 0.014, 0.026), 0.0, 0)
            kit.use("iron", (0.5, 0.47, 0.45))
            kit.box((-half, -0.08, -0.07), (half, -0.018, -0.026), 0.0, 0)
            kit.box((-half, -0.08, 0.026), (half, -0.018, 0.07), 0.0, 0)


def track(kit):
    """The narrow track along the yard, its turntable and the spur into the
    hall behind it."""
    kit.density = 0.0
    g = p.GAUGE / 2
    r = 1.02
    for s in (-1, 1):
        _rail(kit, (p.TRACK_X[0], p.TRACK + s * g), (p.TURN - r, p.TRACK + s * g))
        _rail(kit, (p.TURN + r, p.TRACK + s * g), (p.TRACK_X[1], p.TRACK + s * g))
        _rail(kit, (p.TURN + s * g, p.TRACK - r), (p.TURN + s * g, p.FRONT - 7.4))
    with kit.at(p.TURN, 0.0, p.TRACK):
        kit.use("iron", (0.62, 0.6, 0.58))
        kit.turned([(r + 0.12, -0.05), (r + 0.12, 0.012), (r + 0.02, 0.012), (r + 0.02, -0.03)], 32)
        kit.use("iron", (0.86, 0.82, 0.78))
        kit.disc(r, 0.0, 32)
        kit.use("iron", (0.6, 0.58, 0.56))
        for k in range(8):
            with kit.at(turn=k * 45.0):
                kit.box((-0.02, 0.0, 0.16), (0.02, 0.008, r - 0.04), 0.0, 2)
        kit.turned([(0.14, 0.0), (0.13, 0.02), (0.0, 0.03)], 12)
        for s in (-1, 1):
            kit.use("iron", (1.0, 0.97, 0.93))
            kit.box((-r + 0.03, 0.0, s * g - 0.024), (r - 0.03, 0.024, s * g + 0.024), 0.0, 0)


def drains(kit):
    """Gratings and covers of iron in the concrete, and kerbs."""
    kit.density = 0.0
    for x, z in ((-17.5, -25.4), (1.6, -25.4), (20.6, -25.4), (-25.2, -36.0), (26.0, -12.0), (-26.0, 8.0),
                 (34.0, -25.4), (-38.0, -25.4)):
        with kit.at(x, -0.02, z):
            kit.use("iron", (0.55, 0.54, 0.52))
            kit.box((-0.3, -0.05, -0.24), (0.3, 0.012, 0.24), 0.0, 0)
            kit.use("plain", (0.05, 0.05, 0.05))
            for i in range(5):
                kit.box((-0.22 + i * 0.1, 0.0, -0.18), (-0.18 + i * 0.1, 0.015, 0.18), 0.0, 2)
    for x, z in ((-12.6, -17.2), (13.4, -27.2), (-34.0, -1.0), (28.0, 2.6)):
        with kit.at(x, -0.03, z):
            kit.use("iron", (0.62, 0.6, 0.57))
            kit.turned([(0.36, 0.0), (0.36, 0.014), (0.0, 0.014)], 18)
    z = p.SETTS[1]
    ashore._strip(kit, (-p.EAST, z), (p.EAST, z), 0.012, 0.18, 2.0)
    ashore._strip(kit, (-p.EAST, p.SETTS[0]), (p.EAST, p.SETTS[0]), 0.02, 0.16, 2.0)
    for s in (-1, 1):
        ashore._strip(kit, (s * 31.0, -20.0), (s * 31.0, 19.0), 0.03, 0.16, 2.0)
    ashore._strip(kit, (-31.0, 15.6), (31.0, 15.6), 0.07, 0.14, 1.6)
