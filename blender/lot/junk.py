# SPDX-License-Identifier: GPL-2.0-or-later
"""Things that tell who comes here: a sofa under a tree, a bicycle, a cat, a
ball that nobody can reach, and what lies about on the lot. Imported by together.py."""
import math

import numpy as np

import cargo


def ball_shape(kit, centre, size, sides=10, rows=6, turn=0.0):
    """An egg: `size` are its half axes."""
    with kit.at(*centre, turn=turn):
        profile = [(math.sin(a) * 1.0, -math.cos(a)) for a in np.linspace(0.0, math.pi, rows + 1)]
        pts = []
        for r, h in profile:
            pts.append([(math.sin(2 * math.pi * j / sides) * r * size[0], h * size[1],
                         math.cos(2 * math.pi * j / sides) * r * size[2]) for j in range(sides)])
        kit.surface(pts, closed_u=True)


def pillow(kit, centre, size, puff=0.3, lean=0.0, turn=0.0):
    """A cushion: a box blown up in the middle."""
    w, h, d = (s / 2 for s in size)
    k = 7
    with kit.at(*centre, tilt=lean, turn=turn):
        for side in (1, -1):
            rows = []
            for i in range(k):
                v = -1 + 2 * i / (k - 1)
                row = []
                for j in range(k):
                    u = -1 + 2 * j / (k - 1)
                    rim = (1 - u ** 6) * (1 - v ** 6)
                    bulge = h * (0.25 + 0.75 * rim ** 0.5) + h * puff * (1 - u * u) * (1 - v * v)
                    x = w * u * (1 - 0.05 * abs(v) ** 4)
                    row.append((x, side * bulge if side > 0 else -h * (0.25 + 0.75 * rim ** 0.5), -d * v * (1 - 0.05 * abs(u) ** 4)))
                rows.append(row)
            kit.surface(rows, flip=side < 0)


def sofa(kit):
    """It was good once. Whoever sits on it looks along z."""
    kit.density = 0.0
    cloth, dark = (0.66, 0.55, 0.33), (0.56, 0.46, 0.28)
    kit.use("canvas", dark, size=0.6)
    kit.solid(*_block((-0.98, 0.12, -0.82), (0.98, 0.36, 0.0)), edge=0.05, steps=2)
    # The back leans, the arms are round.
    kit.use("canvas", cloth, size=0.6)
    with kit.at(0.0, 0.3, -0.62, tilt=-9):
        kit.solid(*_block((-0.95, 0.0, -0.2), (0.95, 0.62, 0.06)), edge=0.09, steps=3)
    for s in (-1, 1):
        kit.solid(*_block((s * 0.93 - 0.13, 0.12, -0.84), (s * 0.93 + 0.13, 0.62, 0.04)), edge=0.09, steps=3)
    for x, tone, sink in ((-0.53, 1.0, 0.0), (0.02, 0.93, -0.03), (0.55, 1.03, 0.0)):
        kit.use("canvas", tuple(p * tone for p in cloth), size=0.6)
        pillow(kit, (x, 0.42 + sink, -0.32), (0.55, 0.17, 0.62), 0.45, lean=2)
    for x, lean, turn in ((-0.5, 72, 4), (0.56, 78, -7)):
        kit.use("canvas", (0.7, 0.59, 0.37), size=0.6)
        pillow(kit, (x, 0.68, -0.5), (0.58, 0.16, 0.42), 0.5, lean=lean, turn=turn)
    # The middle one has burst: foam.
    kit.use("plaster", (0.9, 0.8, 0.5))
    ball_shape(kit, (0.1, 0.47, -0.12), (0.11, 0.045, 0.07), 8, 4)
    # A blanket over one arm.
    kit.use("canvas", (0.45, 0.53, 0.47), size=0.5)
    rows = []
    for i, (x, y) in enumerate(((1.085, 0.3), (1.09, 0.56), (1.0, 0.655), (0.88, 0.65), (0.78, 0.52))):
        rows.append([(x, y - 0.01 * (j % 2), -0.62 + j * 0.09 + 0.02 * i) for j in range(6)])
    kit.surface(rows, flip=True)
    kit.surface(rows)
    kit.use("timber", (0.4, 0.3, 0.22))
    for x in (-0.88, 0.88):
        for z in (-0.74, -0.08):
            kit.box((x - 0.03, 0.0, z - 0.03), (x + 0.03, 0.13, z + 0.03), 0.006, 1)


def _block(low, high):
    (a, b, c), (d, e, f) = low, high
    points = [(a, b, c), (d, b, c), (d, b, f), (a, b, f), (a, e, c), (d, e, c), (d, e, f), (a, e, f)]
    return points, [(0, 1, 2, 3), (7, 6, 5, 4), (3, 2, 6, 7), (1, 0, 4, 5), (2, 1, 5, 6), (0, 3, 7, 4)]


def bicycle(kit, paint=(0.34, 0.47, 0.42)):
    """Points to positive x and stands upright; lean it with `kit.at`."""
    kit.density = 0.0
    r = 0.335
    back, front = (-0.51, r), (0.54, r)
    for cx, cy in (back, front):
        kit.use("rubber")
        kit.tube([(cx + math.cos(a) * r, cy + math.sin(a) * r, 0.0)
                  for a in np.linspace(0, 2 * math.pi, 23)[:-1]], 0.02, 5, closed=True)
        kit.use("steel", (0.75, 0.76, 0.76))
        kit.tube([(cx + math.cos(a) * (r - 0.03), cy + math.sin(a) * (r - 0.03), 0.0)
                  for a in np.linspace(0, 2 * math.pi, 23)[:-1]], 0.0125, 4, closed=True)
        for i in range(10):
            a = i / 10 * 2 * math.pi
            kit.tube([(cx, cy, 0.0), (cx + math.cos(a) * r, cy + math.sin(a) * r, 0.0)], 0.003, 3, caps=False)
        kit.tube([(cx, cy, -0.06), (cx, cy, 0.06)], 0.018, 6)
    crank, seat, head, top = (-0.07, 0.29), (-0.22, 0.78), (0.37, 0.72), (0.34, 0.83)
    kit.use("steel", paint)
    for a, b_, w in ((crank, seat, 0.016), (crank, head, 0.018), (seat, top, 0.015), (head, top, 0.019)):
        kit.tube([(*a, 0.0), (*b_, 0.0)], w, 6)
    for z in (-0.05, 0.05):
        kit.tube([(*back, z), (*crank, z * 0.6)], 0.01, 4)
        kit.tube([(*back, z), (seat[0], seat[1] - 0.02, z * 0.3)], 0.009, 4)
        kit.tube([(*front, z), (0.43, 0.6, z), (0.36, 0.71, 0.0)], 0.011, 4)
        # Mudguards.
    for cx, cy in (back, front):
        kit.tube([(cx + math.cos(a) * (r + 0.04), cy + math.sin(a) * (r + 0.04), 0.0)
                  for a in np.linspace(0.2, 2.6, 9)], 0.022, 4)
    kit.use("steel", (0.75, 0.76, 0.76))
    kit.tube([(*top, 0.0), (0.32, 0.95, 0.0)], 0.013, 5)
    kit.tube([(0.18, 0.93, -0.27), (0.3, 0.97, -0.22), (0.34, 0.95, 0.0), (0.3, 0.97, 0.22), (0.18, 0.93, 0.27)],
             0.012, 5)
    kit.tube([(*seat, 0.0), (-0.245, 0.88, 0.0)], 0.013, 5)
    kit.use("rubber")
    for z in (-0.27, 0.27):
        kit.tube([(0.2, 0.935, z), (0.1, 0.915, z)], 0.019, 6)
    kit.use("bark", (0.72, 0.5, 0.36))
    kit.solid([(-0.37, 0.88, -0.08), (-0.1, 0.88, -0.02), (-0.1, 0.88, 0.02), (-0.37, 0.88, 0.08),
               (-0.37, 0.93, -0.08), (-0.1, 0.915, -0.02), (-0.1, 0.915, 0.02), (-0.37, 0.93, 0.08)],
              [(0, 1, 2, 3), (7, 6, 5, 4), (3, 2, 6, 7), (1, 0, 4, 5), (2, 1, 5, 6), (0, 3, 7, 4)], 0.015)
    kit.use("steel", (0.55, 0.56, 0.56))
    with kit.at(crank[0], crank[1], 0.05, tilt=90):
        kit.turned([(0.0, -0.005), (0.09, -0.005), (0.09, 0.005), (0.0, 0.005)], 12)
    kit.tube([(crank[0], crank[1], 0.07), (crank[0] + 0.12, crank[1] - 0.1, 0.075)], 0.009, 4)
    kit.block((crank[0] + 0.12, crank[1] - 0.1, 0.12), (0.09, 0.02, 0.08), 0.0)


def cat(kit, coat=(0.78, 0.56, 0.36)):
    """It sits and watches the match. Looks along positive z."""
    kit.density = 0.0
    kit.use("canvas", coat, size=0.4)
    kit.turned([(0.09, 0.0), (0.115, 0.05), (0.105, 0.14), (0.075, 0.24), (0.055, 0.3), (0.0, 0.32)],
               10, squash=(0.82, 1.15))
    ball_shape(kit, (0.0, 0.345, 0.045), (0.062, 0.055, 0.062), 10, 6)
    for s in (-1, 1):
        kit.add([(s * 0.052, 0.375, 0.045), (s * 0.012, 0.395, 0.045), (s * 0.042, 0.445, 0.035),
                 (s * 0.034, 0.385, 0.015)],
                [[0, 1, 2], [1, 3, 2], [3, 0, 2]] if s < 0 else [[1, 0, 2], [3, 1, 2], [0, 3, 2]],
                [(0, 0), (0.04, 0), (0.02, 0.05)] * 3)
        kit.tube([(s * 0.035, 0.18, 0.08), (s * 0.034, 0.02, 0.115), (s * 0.034, 0.012, 0.145)], [0.022, 0.018, 0.017], 6)
    kit.use("canvas", (0.93, 0.88, 0.8), size=0.4)
    ball_shape(kit, (0.0, 0.325, 0.095), (0.028, 0.02, 0.02), 8, 4)
    ball_shape(kit, (0.0, 0.2, 0.075), (0.04, 0.07, 0.03), 8, 5)
    kit.use("canvas", tuple(p * 0.85 for p in coat), size=0.4)
    kit.tube([(0.02, 0.03, -0.1), (0.13, 0.03, -0.1), (0.2, 0.0, -0.02), (0.21, -0.1, 0.02), (0.19, -0.2, 0.03)],
             [0.026, 0.024, 0.022, 0.02, 0.014], 6)


def football(kit, radius=0.11):
    """An old leather ball."""
    kit.density = 0.0
    kit.use("plain", (0.9, 0.86, 0.76))
    ball_shape(kit, (0.0, 0.0, 0.0), (radius, radius, radius), 14, 9)
    kit.use("plain", (0.2, 0.18, 0.17))
    gold = (1 + 5 ** 0.5) / 2
    for s in (-1, 1):
        for t in (-1, 1):
            for v in ((0, s, t * gold), (s, t * gold, 0), (t * gold, 0, s)):
                d = np.array(v) / np.linalg.norm(v)
                side = np.cross(d, (0.3, 0.9, 0.2))
                side /= np.linalg.norm(side)
                up = np.cross(side, d)
                ring = [d * radius * 0.985 + (side * math.cos(a) + up * math.sin(a)) * radius * 0.36
                        + d * radius * 0.0 for a in np.arange(5) / 5 * 2 * math.pi]
                ring = [p / np.linalg.norm(p) * radius * 1.012 for p in ring]
                kit.add(ring, [[4, 3, 2, 1, 0]], [(0, 0)] * 5)


def tyre(kit, radius=0.31):
    kit.density = 0.0
    kit.use("rubber")
    kit.turned([(radius * 0.62, 0.02), (radius * 0.72, 0.0), (radius - 0.02, 0.01), (radius, 0.04),
                (radius, 0.15), (radius - 0.02, 0.18), (radius * 0.72, 0.19), (radius * 0.62, 0.17),
                (radius * 0.66, 0.095), (radius * 0.62, 0.02)], 18)


def bricks(kit, count=26, spread=0.7, heap=0.34):
    """Bricks somebody meant to use one day."""
    kit.density = 0.0
    tones = [(0.62, 0.38, 0.29), (0.7, 0.47, 0.36), (0.56, 0.34, 0.27), (0.68, 0.58, 0.48)]
    for i in range(count):
        a, r = kit.between(0, 6.28), spread * kit.between(0.0, 1.0) ** 0.7
        y = max(0.0, heap * (1 - r / spread) + kit.between(-0.05, 0.02)) if i > count * 0.4 else 0.0
        flat = i <= count * 0.4
        kit.use("concrete", tones[int(kit.rng.integers(4))]).shade(0.12)
        with kit.at(math.sin(a) * r * 1.35, y + 0.032, math.cos(a) * r, turn=kit.between(0, 180),
                    tilt=0 if flat else kit.between(-24, 24), roll=0 if flat else kit.between(-20, 20)):
            kit.block((0, 0, 0), (0.215, 0.065, 0.1), 0.007, 0)


def ramp(kit):
    """A board on bricks: a jump for bicycles."""
    kit.density = 0.0
    for x in (-0.18, 0.12):
        for k in range(3):
            kit.use("concrete", (0.64, 0.42, 0.32)).shade(0.12)
            kit.block((0.72 + kit.between(-0.01, 0.01), 0.034 + k * 0.066, x), (0.1, 0.063, 0.21), 0.006, 2)
    kit.use("timber", (0.82, 0.74, 0.62))
    kit.beam((-0.95, 0.02, 0.0), (0.82, 0.225, 0.0), 0.5, 0.03, 0.008)


def bucket(kit, paint=(0.62, 0.65, 0.64)):
    kit.density = 0.0
    kit.use("steel", paint)
    kit.turned([(0.0, 0.0), (0.1, 0.0), (0.145, 0.27), (0.152, 0.275), (0.145, 0.282), (0.137, 0.27),
                (0.095, 0.02), (0.0, 0.02)], 14)
    kit.use("iron")
    kit.tube([(math.cos(a) * 0.15, 0.27 - abs(math.sin(a)) * 0.12, math.sin(a) * 0.15) for a in np.linspace(0, math.pi, 9)],
             0.006, 3)


def satchel(kit, paint=(0.6, 0.42, 0.27), flap=(0.52, 0.35, 0.22)):
    """A school bag thrown down on its back."""
    kit.density = 0.0
    kit.use("canvas", paint, size=0.5)
    pillow(kit, (0.0, 0.085, 0.0), (0.4, 0.15, 0.32), 0.25)
    kit.use("canvas", flap, size=0.5)
    pillow(kit, (0.0, 0.135, 0.04), (0.38, 0.09, 0.22), 0.3)
    kit.use("bark", (0.5, 0.38, 0.28))
    for s in (-1, 1):
        kit.tube([(s * 0.1, 0.09, -0.15), (s * 0.13, 0.02, -0.3), (s * 0.16, 0.015, -0.42), (s * 0.04, 0.015, -0.46),
                  (s * 0.05, 0.05, -0.2)], 0.014, 4)
        kit.box((s * 0.1 - 0.015, 0.185, 0.0), (s * 0.1 + 0.015, 0.2, 0.17), 0.0, 2)


def jacket(kit, paint):
    """A jacket dropped in a heap."""
    kit.density = 0.0
    kit.use("canvas", paint, size=0.5)
    rng = kit.rng
    phase = rng.uniform(0, 6.28, 4)
    k = 13
    rows = []
    for i in range(6):
        t = i / 5
        row = []
        for j in range(k):
            a = 2 * math.pi * j / k
            r = (1 - t) ** 0.7 * (0.34 + 0.07 * math.sin(3 * a + phase[0]) + 0.05 * math.sin(5 * a + phase[1]))
            y = 0.17 * math.sin(t * math.pi / 2) * (1 + 0.25 * math.sin(2 * a + phase[2]) * (1 - t))
            row.append((math.sin(a) * r * 1.2, y, math.cos(a) * r))
        rows.append(row)
    kit.surface(rows, closed_u=True)
    kit.tube([(0.2, 0.09, 0.1), (0.42, 0.05, 0.2), (0.6, 0.035, 0.16)], [0.075, 0.06, 0.04], 7)


def spool(kit):
    """A wooden drum that cable came on, now a table."""
    kit.density = 0.0
    for y in (0.0, 0.52):
        kit.use("timber", (0.72, 0.62, 0.48)).shade(0.06)
        kit.turned([(0.0, y), (0.46, y), (0.46, y + 0.05), (0.0, y + 0.05)], 18)
    kit.use("timber", (0.62, 0.52, 0.4))
    kit.turned([(0.2, 0.05), (0.2, 0.52)], 12)


def log(kit, long=1.9):
    """A trunk to sit on."""
    kit.density = 0.0
    kit.use("bark")
    kit.tube([(-long / 2, 0.17, 0.0), (0.0, 0.18, 0.02), (long / 2, 0.16, 0.0)], [0.19, 0.175, 0.165], 11)
    kit.use("timber", (0.86, 0.74, 0.56))
    for s, r in ((-1, 0.178), (1, 0.153)):
        with kit.at(s * (long / 2 + 0.002), 0.17 if s < 0 else 0.16, 0.0, roll=-90 * s):
            kit.disc(r, 0.0, 11)


def crates(kit):
    cargo.crate(kit, (0.62, 0.34, 0.42), 0.86, lid=False)
