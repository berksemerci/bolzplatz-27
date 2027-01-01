# SPDX-License-Identifier: GPL-2.0-or-later
"""The ground of the tram depot: setts, tracks with their switches, the
platform of the stop, the turntable and the streets around. Imported by
depot_all.py."""
import math

import numpy as np

import ashore
import depot_plan as p

RAIL, GROOVE = (0.6, 0.59, 0.57), (0.34, 0.32, 0.31)


def ground(kit):
    """All that is paved, and the land as far as one can see."""
    x0, x1, z0, z1 = p.LIT
    # The first chart: tufts of grass look their light up there.
    here = ashore._chart(kit, x1 - x0, z1 - z0, 9.5)
    origin = (x0, z1)

    def lay(a, c, d, e, layer, **more):
        if c - a > 0.01 and e - d > 0.01:
            ashore._piece(kit, here, origin, (a, c, d, e), layer, **more)

    X, Z = p.CAGE_X - 0.3, p.CAGE_Z - 0.3
    px0, px1, pz0, pz1 = p.PLATFORM
    lane = pz0
    yard = p.FAR_TRACK - 1.55
    grass = dict(cell=1.3, high=lambda x, z: 0.035)
    # The yard before the halls, then the lane with its two tracks.
    lay(x0, x1, z0, yard, "setts")
    lay(x0, x1, yard, lane, "setts", turned=True)
    # Between the lane and the cage: the platform, a place to stand, and
    # where the men of the tracks keep their things.
    lay(-p.EAST, px0, lane, -Z, "flags")
    lay(px0, px1, lane, pz1, "flags", y=p.STEP, waves=0.004)
    lay(px0, px1, pz1, -Z, "clinker")
    lay(px1, 6.2, lane, -Z, "clinker")
    lay(6.2, p.EAST, lane, pz1, "ballast", waves=0.03)
    lay(6.2, p.EAST, pz1, -Z, "clinker")
    # Both ends: a store in the open on the left, grass and a way on the right.
    lay(-p.EAST, -X, -Z, Z, "gravel", waves=0.03)
    lay(X, 25.0, -Z, Z, "clinker")
    lay(25.0, p.EAST - 0.6, -Z + 1.0, Z - 1.0, "lawn", **grass)
    lay(25.0, p.EAST - 0.6, -Z, -Z + 1.0, "clinker")
    lay(25.0, p.EAST - 0.6, Z - 1.0, Z, "clinker")
    lay(p.EAST - 0.6, p.EAST, -Z, Z, "clinker")
    # Towards the camera.
    lay(-p.EAST, p.EAST, Z, 15.6, "clinker")
    lay(-p.EAST, -3.0, 15.6, p.NEAR - 0.5, "lawn", **grass)
    lay(3.0, p.EAST, 15.6, p.NEAR - 0.5, "lawn", **grass)
    lay(-3.0, 3.0, 15.6, p.NEAR - 0.5, "clinker")
    lay(-p.EAST, p.EAST, p.NEAR - 0.5, p.NEAR, "flags")
    for s in (-1, 1):
        def strip(u, v, layer, **more):
            u, v = sorted((s * u, s * v))
            lay(u, v, lane, p.NEAR, layer, **more)
        strip(p.EAST, p.EAST + 2.2, "setts", y=p.ROAD)
        strip(p.EAST + 2.2, p.EAST + p.STREET - 2.2, "asphalt", y=p.ROAD, high=lambda x, z: 0.03)
        strip(p.EAST + p.STREET - 2.2, p.EAST + p.STREET, "setts", y=p.ROAD)
        strip(p.EAST + p.STREET, x1, "flags", y=0.02)
        # The lane goes on between the houses.
        a, c = sorted((s * x1, s * 84.0))
        on = ashore._chart(kit, c - a, lane - z0, 3.0)
        ashore._piece(kit, on, (a, lane), (a, c, z0, lane), "setts", cell=4.0)
    near = ashore._chart(kit, 2 * 84.0, p.NEAR_FRONT - p.NEAR, 4.0)
    corner = (-84.0, p.NEAR_FRONT)
    curb = p.NEAR + p.STREET
    for a, c, layer, y in ((p.NEAR, p.NEAR + 2.2, "setts", p.ROAD),
                           (p.NEAR + 2.2, curb - 2.2, "asphalt", p.ROAD + 0.03),
                           (curb - 2.2, curb, "setts", p.ROAD), (curb, p.NEAR_FRONT, "flags", 0.02)):
        ashore._piece(kit, near, corner, (-84.0, 84.0, a, c), layer, cell=4.0, y=y)
    # Behind the halls and beyond the houses nobody walks.
    for a, c, d, e, layer in ((-420, 420, -420, z0, "asphalt"), (-420, 420, p.NEAR_FRONT, 420, "asphalt"),
                              (-420, -84.0, z0, p.NEAR_FRONT, "asphalt"), (84.0, 420, z0, p.NEAR_FRONT, "asphalt"),
                              (-84.0, -x1, lane, p.NEAR, "asphalt"), (x1, 84.0, lane, p.NEAR, "asphalt")):
        far = ashore._chart(kit, c - a, e - d, 0.25)
        ashore._piece(kit, far, (a, e), (a, c, d, e), layer, cell=60.0, y=-0.12)


def _ribbon(kit, path, off, wide, y):
    """A flat strip along a path of (x, z), `off` metres to its right."""
    path = np.asarray(path, dtype=float)
    ahead = np.gradient(path, axis=0)
    ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
    right = np.stack([-ahead[:, 1], ahead[:, 0]], -1)
    rows = []
    for d in (off + wide / 2, off - wide / 2):
        at = path + right * d
        rows.append([(x, y, z) for x, z in at])
    kit.surface(rows)


def _fine(path, most=3.0):
    """The same path with more points on its long stretches."""
    out = [path[0]]
    for a, c in zip(path, path[1:]):
        steps = max(1, math.ceil(math.hypot(c[0] - a[0], c[1] - a[1]) / most))
        out.extend((a[0] + (c[0] - a[0]) * i / steps, a[1] + (c[1] - a[1]) * i / steps) for i in range(1, steps + 1))
    return out


def rails(kit):
    """The tracks: two heads of bright steel, each with its groove, and the
    smooth strip the setts leave beside them."""
    kit.density = 0.0
    for n, path in enumerate(p.tracks()):
        path = _fine(path)
        lift = 0.0008 * (n % 5)
        for s in (-1, 1):
            kit.use("steel", RAIL)
            _ribbon(kit, path, s * (p.GAUGE + 0.035), 0.075, -0.008 + lift)
            kit.use("plain", (0.2, 0.19, 0.18))
            _ribbon(kit, path, s * (p.GAUGE - 0.03), 0.055, -0.014 + lift)
            kit.use("iron", GROOVE)
            _ribbon(kit, path, s * (p.GAUGE - 0.075), 0.035, -0.01 + lift)


def _switch(kit, x, z, side, towards=1):
    """The plates of a switch and the box of its lever beside the track."""
    kit.use("iron", (0.7, 0.66, 0.62))
    for s in (-1, 1):
        kit.box((x - 0.15, -0.03, z + s * p.GAUGE - 0.11), (x + 2.3, -0.004, z + s * p.GAUGE + 0.1), 0.0, 0)
    kit.box((x + 0.2, -0.03, z - p.GAUGE), (x + 0.42, -0.005, z + p.GAUGE), 0.0, 2)
    with kit.at(x + 0.3, 0.0, z + side * 1.15, turn=0 if side > 0 else 180):
        lever(kit, towards)


def lever(kit, towards=1):
    """The lever of a switch: a low iron box, a bar with a round weight that
    is painted white below and black above."""
    kit.use("iron", (0.62, 0.6, 0.58))
    kit.box((-0.34, -0.05, -0.16), (0.34, 0.13, 0.16), 0.02, 0)
    kit.box((-0.05, 0.1, -0.12), (0.05, 0.3, 0.12), 0.012, 1)
    a = math.radians(38) * towards
    tip = (math.sin(a) * 0.62, 0.22 + math.cos(a) * 0.62, 0.0)
    kit.use("steel", (0.3, 0.31, 0.32))
    kit.beam((0.0, 0.2, 0.0), tip, 0.035, 0.05, 0.006)
    for k, paint in ((0.52, (0.9, 0.89, 0.85)), (0.66, (0.16, 0.16, 0.17))):
        with kit.at(tip[0] * k / 0.62, 0.22 + (tip[1] - 0.22) * k / 0.62 * 0.95, 0.0, tilt=90):
            kit.use("plain", paint)
            kit.turned([(0.0, -0.05), (0.1, -0.05), (0.12, -0.03), (0.12, 0.03), (0.1, 0.05), (0.0, 0.05)], 14)


def switches(kit):
    kit.density = 0.0
    radius = abs(p.FRONT - p.FAR_TRACK) - 1.2
    for i, x in enumerate(p.gates()):
        s = 1 if i < 5 else -1
        at = x - s * radius
        _switch(kit, at if s > 0 else at - 2.2, p.FAR_TRACK, 1, s)
    _switch(kit, 6.8, p.NEAR_TRACK, -1)


def turntable(kit):
    """A turntable that lies level with the yard: planks on a steel ring, a
    track over it, the bar to push it by."""
    kit.density = 0.0
    x, z, radius = p.TABLE
    with kit.at(x, 0.0, z):
        kit.use("concrete", (0.72, 0.7, 0.66))
        kit.disc(radius + 0.5, -0.012, 48, inner=radius + 0.08)
        kit.use("plain", (0.06, 0.06, 0.06))
        kit.disc(radius + 0.08, -0.018, 48, inner=radius)
        kit.use("steel", (0.46, 0.45, 0.44))
        kit.turned([(radius, -0.06), (radius, 0.012), (radius - 0.16, 0.012)], 48)
        with kit.at(turn=-9):
            kit.use("timber", (0.62, 0.52, 0.42))
            inner = radius - 0.16
            count = 38
            for i in range(count):
                a = -inner + 2 * inner * i / count
                c = a + 2 * inner / count
                m = min(abs(a), abs(c)) if a * c > 0 else 0.0
                half = math.sqrt(max(inner * inner - max(abs(a), abs(c)) ** 2, 0.01)) * 0.6 \
                    + math.sqrt(max(inner * inner - m * m, 0.0)) * 0.4
                kit.use("timber", (0.62, 0.52, 0.42)).shade(0.14)
                kit.box((-half, -0.05, a + 0.008), (half, 0.006, c - 0.008), 0.0, 0)
            for s in (-1, 1):
                kit.use("steel", RAIL)
                kit.box((s * (p.GAUGE + 0.035) - 0.04, 0.0, -radius + 0.05),
                        (s * (p.GAUGE + 0.035) + 0.04, 0.03, radius - 0.05), 0.0, 2)
                kit.use("steel", (0.4, 0.4, 0.4))
                kit.box((s * 1.5 - 0.07, 0.0, -radius + 0.35), (s * 1.5 + 0.07, 0.035, radius - 0.35), 0.0, 2)
            # The bar, and the latch that holds the table.
            kit.use("steel", (0.78, 0.62, 0.24))
            for s in (-1, 1):
                kit.tube([(s * 1.9, 0.0, s * (radius - 0.7)), (s * 1.9, 0.5, s * (radius - 0.55)),
                          (s * 1.9, 0.95, s * (radius + 0.3)), (s * 1.9, 0.98, s * (radius + 1.1))], 0.035, 7)
            kit.use("iron", (0.7, 0.66, 0.6))
            kit.box((0.95, 0.0, radius - 0.5), (1.25, 0.16, radius + 0.25), 0.02, 2)


def buffer_stop(kit):
    """The end of a track: bent rails, a beam in red and white. It stops what
    comes from positive x."""
    kit.use("iron", (0.62, 0.55, 0.5))
    for s in (-1, 1):
        kit.tube([(0.9, 0.02, s * p.GAUGE), (0.35, 0.3, s * p.GAUGE), (0.05, 0.72, s * p.GAUGE),
                  (0.0, 0.95, s * p.GAUGE)], 0.055, 6)
        kit.beam((-1.0, 0.02, s * p.GAUGE), (0.0, 0.85, s * p.GAUGE), 0.09, 0.09, 0.01)
    for i in range(6):
        kit.use("timber", (0.86, 0.84, 0.78) if i % 2 else (0.72, 0.22, 0.17))
        kit.box((-0.05, 0.66, -1.05 + i * 0.35), (0.12, 0.98, -0.7 + i * 0.35), 0.01, 2)


def edges(kit):
    """Kerbs, the edge of the platform, the steps at its ends."""
    kit.density = 0.0
    x0, x1, z0, z1 = p.PLATFORM
    count = round((x1 - x0) / 1.25)
    for i in range(count):
        a = x0 + (x1 - x0) * i / count
        kit.use("concrete", (0.86, 0.84, 0.79)).shade(0.08)
        kit.box((a + 0.004, -0.15, z0 - 0.02), (a + (x1 - x0) / count - 0.004, p.STEP + 0.012, z0 + 0.3), 0.016, 0)
        # A white line that feet have worn.
        if kit.rng.random() < 0.9:
            kit.use("plaster", (0.95, 0.94, 0.9))
            kit.box((a + kit.between(0.0, 0.2), p.STEP + 0.008, z0 + 0.34),
                    (a + (x1 - x0) / count - kit.between(0.0, 0.15), p.STEP + 0.012, z0 + 0.43), 0.0, 0)
    ashore._strip(kit, (x0, z1), (x1, z1), p.STEP + 0.01, 0.14, edge=0.012)
    for x in (x0, x1):
        ashore._strip(kit, (x, z0), (x, z1), p.STEP + 0.01, 0.16, 0.7)
    # Old sleepers hold the ballast back.
    at = 6.2
    while at < p.EAST - 1.0:
        kit.use("timber", (0.42, 0.35, 0.29)).shade(0.15)
        kit.box((at + 0.02, -0.1, -15.02), (min(at + 2.5, p.EAST) - 0.02, 0.09 + kit.between(-0.01, 0.01), -14.84),
                0.014, 0)
        at += 2.5
    ashore._strip(kit, (25.0, -11.8), (25.0, 11.8))
    ashore._strip(kit, (p.EAST - 0.6, -11.8), (p.EAST - 0.6, 11.8))
    for z in (-11.84, 11.84):
        ashore._strip(kit, (25.0, z), (p.EAST - 0.6, z))
    for s in (-1, 1):
        ashore._strip(kit, (s * 3.0, 15.6), (s * p.EAST, 15.6), long=1.5)
        ashore._strip(kit, (s * 3.0, 15.6), (s * 3.0, p.NEAR - 0.5))
        for x in (p.EAST, p.EAST + p.STREET):
            ashore._strip(kit, (s * x, -16.9), (s * x, p.NEAR), 0.03, 0.2, 1.6)
    ashore._strip(kit, (-p.EAST, p.NEAR), (p.EAST, p.NEAR), 0.0, 0.2, 1.6)
