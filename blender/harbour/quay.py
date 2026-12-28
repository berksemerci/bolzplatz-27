# SPDX-License-Identifier: GPL-2.0-or-later
"""The quay itself: its paving, coping and wall, the rails of the crane, the
jetty, bollards, ladders, lamps. Imported by build.py."""
import math

import numpy as np

import plan as p


def _field(kit, x0, x1, z0, z1, layer, cell=2.0, y=p.GROUND, waves=0.012, turned=False,
           paint=(1.0, 1.0, 1.0)):
    """A piece of level ground that is not quite even."""
    kit.use(layer, paint)
    nx = max(1, round((x1 - x0) / cell))
    nz = max(1, round((z1 - z0) / cell))
    xs = np.linspace(x0, x1, nx + 1)
    zs = np.linspace(z1, z0, nz + 1)

    def height(x, z):
        return y + waves * (0.5 * math.sin(x * 0.83 + z * 0.41) + 0.3 * math.sin(x * 0.31 - z * 1.3)
                            + 0.2 * math.sin(x * 1.9 + z * 2.3) - 1.0)

    points = [(x, height(x, z), z) for z in zs for x in xs]
    faces, uv, light = [], [], []
    for i in range(nz):
        for j in range(nx):
            a = i * (nx + 1) + j
            ring = [a, a + 1, a + nx + 2, a + nx + 1]
            faces.append(ring)
            for k in ring:
                x, _, z = points[k]
                uv.append((z, x) if turned else (x, -z))
                light.append((x - x0, z1 - z))
    kit.add(points, faces, uv, light, [0] * len(faces), [(x1 - x0, z1 - z0)])


def paving(kit):
    """Everything that lies flat, except the pitch."""
    X, Z = p.CAGE_X, p.CAGE_Z
    inner = p.EDGE + 0.55
    with kit.light(15.0):
        # Under the foot of the fence, so that nothing shows between.
        _field(kit, -34.0, 34.0, inner, -Z + 0.3, "setts", 1.7)
    with kit.light(11.0):
        for s in (-1, 1):
            a, b = sorted((s * (X - 0.3), s * 34.0))
            _field(kit, a, b, -Z + 0.3, 4.0, "setts", 2.0)
            _field(kit, a, b, 4.0, p.STREET, "setts", 2.0)
        _field(kit, -X + 0.3, X - 0.3, Z - 0.3, p.STREET, "setts", 2.0)
    with kit.light(7.0):
        for s in (-1, 1):
            a, b = sorted((s * 34.0, s * p.SETTS_X))
            _field(kit, a, b, inner, p.STREET, "setts", 3.0)
    with kit.light(5.0):
        _field(kit, -p.SETTS_X, p.SETTS_X, p.STREET, p.STREET_END, "asphalt", 4.0, y=-0.12)
        _field(kit, -p.SETTS_X, p.SETTS_X, p.STREET_END + 0.2, p.FRONT + 1.0, "setts", 4.0)
    with kit.light(1.2):
        for s in (-1, 1):
            a, b = sorted((s * p.SETTS_X, s * p.REACH))
            _field(kit, a, b, inner, 90.0, "asphalt", 12.0)
    with kit.light(0.8):
        _field(kit, -p.SETTS_X, p.SETTS_X, p.FRONT + 1.0, 90.0, "asphalt", 12.0)
        _field(kit, -p.REACH, p.REACH, -200.0, p.FAR_EDGE - 0.4, "asphalt", 17.0, y=0.0)
    # Land as far as one can see.
    with kit.light(0.2):
        for x0, x1, z0, z1 in ((-420, 420, 90, 420), (-420, 420, -420, -200),
                               (-420, -p.REACH, p.EDGE, 90), (p.REACH, 420, p.EDGE, 90),
                               (-420, -p.REACH, -200, p.FAR_EDGE),
                               (p.REACH, 420, -200, p.FAR_EDGE)):
            _field(kit, x0, x1, z0, z1, "asphalt", 60.0, y=-0.05)


def edge(kit):
    """The coping of the quay, block by block, the wall below it, kerbs."""
    rng = kit.rng
    kit.density = 11.0
    x = -p.SETTS_X
    while x < p.SETTS_X - 0.05:
        long = min(kit.between(0.95, 1.6), p.SETTS_X - x)
        kit.use("concrete", (0.93, 0.92, 0.89)).shade(0.12)
        lift = kit.between(-0.012, 0.012)
        with kit.at(x + long * 0.5, 0.055 + lift, p.EDGE + 0.27, turn=kit.between(-0.35, 0.35),
                    roll=kit.between(-0.35, 0.35)):
            kit.block((0.0, -0.2, 0.0), (long - 0.014, 0.4, 0.56 + kit.between(-0.02, 0.02)),
                      0.028, 0)
        x += long
    kit.density = 2.0
    for s in (-1, 1):
        a, b = sorted((s * p.SETTS_X, s * p.REACH))
        kit.use("concrete", (0.93, 0.92, 0.89))
        kit.box((a, -0.35, p.EDGE), (b, 0.055, p.EDGE + 0.55), 0.03, 0)
    # The wall down to the water, seen from the boats only.
    kit.density = 4.0
    for i in range(16):
        a = -p.SETTS_X + i * 8.0
        kit.use("concrete", (0.72, 0.71, 0.67)).shade(0.05)
        kit.surface([[(a + 8.0, p.WATER - 0.03, p.EDGE + 0.05), (a, p.WATER - 0.03, p.EDGE + 0.05)],
                     [(a + 8.0, -0.3, p.EDGE + 0.05), (a, -0.3, p.EDGE + 0.05)]])
    # Weed where the water reaches.
    kit.density = 0.0
    kit.use("moss", (1.0, 1.0, 1.0))
    for i in range(32):
        a = -p.SETTS_X + i * 4.0
        kit.surface([[(a + 4.0, p.WATER - 0.03, p.EDGE + 0.035), (a, p.WATER - 0.03, p.EDGE + 0.035)],
                     [(a + 4.0, p.WATER + 0.14, p.EDGE + 0.045),
                      (a, p.WATER + 0.14 + 0.05 * rng.random(), p.EDGE + 0.045)]])
    # A gutter between coping and setts, and the kerbs of the street.
    kit.density = 6.0
    for z, y in ((p.STREET, 0.0), (p.STREET_END, 0.0)):
        x = -p.SETTS_X
        while x < p.SETTS_X - 0.05:
            long = min(1.6 if abs(x) < 34 else 8.0, p.SETTS_X - x)
            kit.use("concrete", (0.86, 0.85, 0.82)).shade(0.1)
            kit.box((x + 0.006, -0.3, z), (x + long - 0.006, y + kit.between(-0.008, 0.005), z + 0.2),
                    0.02, 0)
            x += long


def rails(kit):
    """The track of the crane, sunk into the setts."""
    kit.density = 0.0
    for z in (-19.6, -15.7):
        for i in range(24):
            a = -72.0 + i * 6.0
            kit.use("iron", (0.9, 0.86, 0.82))
            kit.box((a, -0.08, z - 0.028), (a + 5.985, -0.006, z + 0.028), 0.008, 0)
            kit.use("iron", (0.55, 0.52, 0.5))
            kit.box((a, -0.08, z - 0.075), (a + 6.0, -0.03, z - 0.028), 0.0, 0)
            kit.box((a, -0.08, z + 0.028), (a + 6.0, -0.03, z + 0.075), 0.0, 0)


def bollard(kit, ropes=0):
    """A bollard of cast iron with a mushroom head, a rope around it."""
    kit.use("concrete", (0.8, 0.79, 0.76))
    kit.box((-0.34, -0.1, -0.34), (0.34, 0.045, 0.34), 0.02)
    kit.use("iron")
    kit.turned([(0.27, 0.045), (0.275, 0.08), (0.25, 0.1), (0.17, 0.14), (0.145, 0.24),
                (0.14, 0.38), (0.165, 0.44), (0.235, 0.475), (0.255, 0.52), (0.235, 0.57),
                (0.15, 0.61), (0.0, 0.625)], 16)
    for a in range(4):
        with kit.at(turn=45 + 90 * a):
            kit.use("iron")
            with kit.at(0.225, 0.095, 0.0):
                kit.turned([(0.022, 0.0), (0.022, 0.018), (0.0, 0.022)], 6)
    if ropes:
        path = []
        for i in range(15 * ropes):
            a = i / 15 * 2 * math.pi
            r = 0.168 + 0.01 * math.sin(a * 1.7)
            path.append((math.cos(a) * r, 0.19 + 0.042 * i / 15 + 0.008 * math.sin(a * 2.3),
                         math.sin(a) * r))
        kit.rope(path, 0.022)


def hang(a, b, sag, count=14):
    """The way a rope hangs between two points."""
    a, b = np.asarray(a, dtype=float), np.asarray(b, dtype=float)
    t = np.linspace(0.0, 1.0, count)[:, None]
    path = a * (1 - t) + b * t
    path[:, 1] -= (4.0 * sag * t * (1 - t))[:, 0]
    return path


def ring(kit, radius=0.11, thick=0.016):
    """An iron ring that lies on the ground in its eye."""
    kit.use("iron")
    path = [(math.sin(a) * radius, thick + 0.012, math.cos(a) * radius + radius)
            for a in np.linspace(0, 2 * math.pi, 14)[:-1]]
    kit.tube(path, thick, 6, closed=True)
    kit.block((0.0, 0.015, 0.0), (0.09, 0.05, 0.05), 0.012)


def ladder(kit):
    """Down the wall of the quay, with a hoop to hold on to at the top."""
    kit.use("steel", (0.78, 0.62, 0.2))
    for s in (-0.2, 0.2):
        kit.tube([(s, p.WATER - 0.02, -0.06), (s, 0.05, -0.06), (s, 0.5, -0.05), (s, 0.62, 0.04),
                  (s, 0.62, 0.3), (s, 0.52, 0.4), (s, 0.05, 0.42)], 0.02, 6)
    for i in range(4):
        kit.tube([(-0.2, -0.75 + 0.27 * i, -0.06), (0.2, -0.75 + 0.27 * i, -0.06)], 0.014, 5)


def lamp(kit):
    """An old lamp post of cast iron with a bracket and a wide shade. Its light
    hangs over positive z."""
    kit.use("iron", (0.75, 0.85, 0.82))
    kit.turned([(0.2, -0.05), (0.2, 0.05), (0.175, 0.09), (0.165, 0.5), (0.135, 0.56),
                (0.1, 0.62), (0.115, 0.68), (0.08, 0.74), (0.072, 1.6), (0.09, 1.65), (0.068, 1.7),
                (0.052, 3.9), (0.075, 3.95), (0.075, 4.02), (0.045, 4.08), (0.042, 4.9),
                (0.065, 4.95), (0.0, 5.12)], 10)
    arm = [(0.0, 4.45, 0.03), (0.0, 4.8, 0.12), (0.0, 5.02, 0.4), (0.0, 5.05, 0.75),
           (0.0, 4.98, 1.02), (0.0, 4.86, 1.1)]
    kit.tube(arm, 0.024, 6)
    curl = [(0.0, 4.2 + 0.0, 0.05), (0.0, 4.35, 0.32), (0.0, 4.58, 0.42), (0.0, 4.72, 0.32),
            (0.0, 4.66, 0.22), (0.0, 4.58, 0.26)]
    kit.tube(curl, 0.014, 5)
    with kit.at(0.0, 4.6, 1.1):
        kit.use("steel", (0.2, 0.34, 0.32))
        kit.turned([(0.31, -0.01), (0.3, 0.02), (0.22, 0.09), (0.1, 0.15), (0.075, 0.24),
                    (0.03, 0.29), (0.0, 0.3)], 14)
        kit.use("plain", (0.86, 0.86, 0.82))
        kit.turned([(0.09, 0.13), (0.215, 0.085), (0.31, -0.01)][::-1][::-1], 14)
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        kit.turned([(0.0, -0.09), (0.06, -0.07), (0.085, -0.01), (0.07, 0.06), (0.04, 0.1)], 10)


def jetty(kit, length=15.5, width=2.3):
    """A wooden jetty out from the quay (towards negative z from the origin),
    its boards at the height of the coping."""
    rng = kit.rng
    half = width * 0.5
    top = -0.02
    kit.density = 10.0
    kit.use("deck")
    # The boards are laid across, so the grain runs along x.
    count = round(length / 0.2)
    step = length / count
    group = 8
    for g in range(0, count, group):
        k = min(group, count - g)
        for i in range(k):
            z = -(g + i + 0.5) * step
            kit.density = 10.0 if i % 1 == 0 else 0.0
            tone = kit.between(0.8, 1.0)
            kit.use("timber", (0.62 * tone, 0.6 * tone, 0.57 * tone))
            over = kit.between(-0.03, 0.03)
            with kit.at(over, top + kit.between(-0.006, 0.006), z, turn=kit.between(-0.5, 0.5)):
                kit.box((-half, -0.05, -step * 0.5 + 0.007), (half, 0.0, step * 0.5 - 0.007),
                        0.009, 0)
    kit.density = 0.0
    kit.use("timber", (0.5, 0.45, 0.4))
    for x in (-half + 0.2, 0.0, half - 0.2):
        kit.box((x - 0.08, top - 0.27, -length + 0.1), (x + 0.08, top - 0.052, 0.0), 0.01, 2)
    piles = 5
    for i in range(piles):
        z = -1.4 - i * (length - 1.8) / (piles - 1)
        kit.use("timber", (0.46, 0.41, 0.36))
        kit.box((-half - 0.1, top - 0.45, z - 0.09), (half + 0.1, top - 0.27, z + 0.09), 0.012, 0)
        for s in (-1, 1):
            tall = 0.75 if i % 2 == 0 or i == piles - 1 else 0.12
            lean = kit.between(-0.02, 0.02)
            kit.use("timber", (0.42, 0.37, 0.32)).shade(0.12)
            foot = (s * (half + 0.17), p.WATER - 0.02, z)
            head = (s * (half + 0.17) + lean, tall, z + lean)
            kit.tube([foot, tuple(0.5 * (np.array(foot) + head)), head], [0.15, 0.145, 0.135], 9)
            kit.use("moss")
            kit.tube([foot, (foot[0], p.WATER + kit.between(0.12, 0.2), z)], 0.156, 9, caps=False)
            if tall > 0.5:
                kit.use("iron")
                with kit.at(head[0], head[1] - 0.05, head[2]):
                    kit.turned([(0.142, 0.0), (0.142, 0.05), (0.12, 0.075), (0.0, 0.09)], 9)
                path = [(foot[0] + math.cos(a) * 0.165, 0.32 + 0.045 * k + 0.045 * a / 6.28,
                         z + math.sin(a) * 0.165) for k in range(2)
                        for a in np.linspace(0, 2 * math.pi, 12)[:-1]]
                kit.rope(path, 0.02)
