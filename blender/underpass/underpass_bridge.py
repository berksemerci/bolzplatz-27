# SPDX-License-Identifier: GPL-2.0-or-later
"""The raised road: two rows of piers whose heads carry long beams, the deck
on them with its edge and the wall against noise, its drains, and the lamps
below. Imported by underpass_all.py."""
import math

import numpy as np

import underpass_murals as murals
import underpass_plan as p

CONCRETE, WORN = (0.8, 0.79, 0.75), (0.68, 0.67, 0.64)
DARK = (0.42, 0.42, 0.41)
ZINC = (0.66, 0.69, 0.7)
GUTTER = (0.5, 0.52, 0.52)
## What each pier of the near and of the far row is painted with.
NEAR_PAINT = {-4: "blocks", -3: "leaves", -2: "rough", -1: "stripes", 0: "eyes", 1: "cat", 2: "blocks", 3: "rough"}
FAR_PAINT = {-3: "rough", -2: "stripes", -1: "leaves", 0: "blocks", 1: "rough", 2: "eyes"}


def _ring(half_x, half_z, cut):
    """The outline of a pier from above, from the middle of its back round by
    its left side, its front and its right side."""
    a, c = half_x, half_z
    return [(0.0, -c), (-a + cut, -c), (-a, -c + cut), (-a, c - cut), (-a + cut, c), (a - cut, c), (a, c - cut),
            (a, -c + cut), (a - cut, -c), (0.0, -c)]


def _run(ring):
    """How far along the outline each of its corners is."""
    return np.concatenate([[0.0], np.cumsum([math.dist(a, b) for a, b in zip(ring, ring[1:])])])


def pier(kit, paint, seed, near=True):
    """One pier, its head spread towards both sides, and what is painted on
    it. It stands at the origin."""
    half_x, half_z = p.PIER
    ring = _ring(half_x, half_z, p.CUT)
    levels = [(-0.1, 1.0), (4.35, 1.0), (4.7, 1.06), (5.05, 1.24), (5.42, 1.62)]
    with kit.light(9.0 if near else 1.5):
        kit.use("concrete", CONCRETE).shade(0.05)
        kit.surface([[(x * wide, y, z * (1.0 + (wide - 1.0) * 0.35)) for x, z in ring] for y, wide in levels])
    if not near:
        return
    with kit.light(0.0):
        kit.use("concrete", WORN)
        foot = _ring(half_x + 0.16, half_z + 0.16, p.CUT)
        kit.surface([[(x, y, z) for x, z in foot] for y in (-0.1, 0.24)]
                    + [[(x * 0.93, 0.32, z * 0.93) for x, z in foot]])
        # Where the boards of its mould met.
        kit.use("plain", DARK)
        for y in (1.45, 2.9, 4.34):
            kit.surface([[(x * 1.003, y + d, z * 1.003) for x, z in ring] for d in (-0.012, 0.012)])
    if paint:
        at = _run(ring)
        front = float((at[4] + at[5]) / 2)
        skin = murals.pier(float(at[-1]), 4.3, front, paint, seed)

        def place(u, y):
            x, z = np.interp(u, at, [q[0] for q in ring]), np.interp(u, at, [q[1] for q in ring])
            return x * 1.01, y, z * 1.014

        skin.lay(kit, density=10.0, place=place, folds=[float(a) for a in at[1:-1]])


def head(kit, near=True):
    """The beam across two piers, along z, its ends tapered."""
    z0, z1 = p.BACK + 0.45, p.FRONT - 0.35
    low, top, half = 5.4, p.LOW - 0.14, 0.86
    kit.use("concrete", CONCRETE).shade(0.04)
    with kit.light(7.0 if near else 0.8):
        side = [(z0, 5.95), (z0 + 1.5, low), (z1 - 1.5, low), (z1, 5.95), (z1, top), (z0, top)]
        points = [(-half, y, z) for z, y in side] + [(half, y, z) for z, y in side]
        faces = [[0, 1, 2, 3, 4, 5], [11, 10, 9, 8, 7, 6]]
        faces += [[i, i + 6, (i + 1) % 6 + 6, (i + 1) % 6] for i in range(6)]
        kit.solid(points, faces, 0.03 if near else 0.0, 2)
    if near:
        with kit.light(0.0):
            for z in p.BEAMS:
                kit.use("rubber", (0.5, 0.5, 0.5))
                kit.box((-0.4, top, z - 0.24), (0.4, p.LOW, z + 0.24), 0.0)


def _beam(kit, x0, x1, z, near):
    """One of the long beams between two heads, shaped like a T on its foot."""
    low, high = p.LOW, p.LOW + p.BEAM
    foot, web = 0.34, 0.13
    half = [(-foot, low), (foot, low), (foot, low + 0.2), (web, low + 0.42), (web, high - 0.18), (0.62, high),
            (-0.62, high),
            (-web, high - 0.18), (-web, low + 0.42), (-foot, low + 0.2)]
    with kit.light(5.0 if near else 0.5):
        kit.use("concrete", CONCRETE).shade(0.05)
        rows = [[(x, y, z + d) for d, y in half + half[:1]] for x in (x1, x0)]
        kit.surface(rows)


def below(kit, x0, x1, near=True):
    """What one sees of the deck from below: the long beams and the slab from
    x0 to x1."""
    for a in np.arange(x0, x1 - 0.1, p.SPAN):
        gap = 0.03 if near else 0.0
        for z in p.BEAMS:
            _beam(kit, a + gap, a + p.SPAN - gap, z, near)
        if near:
            # Short beams hold the long ones apart.
            with kit.light(3.0):
                kit.use("concrete", WORN)
                for x in (a + p.SPAN / 3, a + 2 * p.SPAN / 3):
                    for z, other in zip(p.BEAMS, p.BEAMS[1:]):
                        kit.box((x - 0.12, p.LOW + 0.4, other + 0.13), (x + 0.12, p.LOW + p.BEAM - 0.05, z - 0.13),
                                0.0, 2)
    with kit.light(3.0 if near else 0.4):
        kit.use("concrete", WORN)
        kit.box((x0, p.LOW + p.BEAM, p.BACK + 0.3), (x1, p.TOP - 0.1, p.FRONT - 0.3), 0.0, 0)


def deck(kit, x0, x1, near=True):
    """The road, its edges and the noise barrier from x0 to x1."""
    spans = np.arange(x0, x1 - 0.1, p.SPAN)
    for z, s in ((p.FRONT, 1), (p.BACK, -1)):
        with kit.light((6.0 if s > 0 else 2.0) if near else 0.4):
            # The edge, cast in lengths, leans out a little at its foot.
            for a in spans if near else (x0,):
                c = a + p.SPAN if near else x1
                kit.use("concrete", CONCRETE).shade(0.05)
                outline = [(z - s * 0.42, p.LOW + p.BEAM - 0.02), (z - s * 0.05, p.LOW + p.BEAM - 0.1),
                           (z, p.LOW + p.BEAM + 0.2),
                           (z - s * 0.08, p.PARAPET), (z - s * 0.36, p.PARAPET), (z - s * 0.42, p.TOP)]
                points = [(a + 0.02, y, q) for q, y in outline] + [(c - 0.02, y, q) for q, y in outline]
                faces = [list(range(6)), list(range(6, 12))[::-1]]
                faces += [[i, i + 6, (i + 1) % 6 + 6, (i + 1) % 6] for i in range(6)]
                if s < 0:
                    faces = [f[::-1] for f in faces]
                kit.solid(points, faces, 0.0, 0)
    with kit.light(1.2 if near else 0.2):
        kit.use("rubber", (0.72, 0.72, 0.74))
        kit.add([(x0, p.TOP, p.FRONT - 0.4), (x1, p.TOP, p.FRONT - 0.4), (x1, p.TOP, p.BACK + 0.4),
                 (x0, p.TOP, p.BACK + 0.4)],
                [[0, 1, 2, 3]], [(x0, 0), (x1, 0), (x1, 13), (x0, 13)], [(0, 0), (x1 - x0, 0), (x1 - x0, 13), (0, 13)],
                [0], [(x1 - x0, 13.0)])
    with kit.light(0.0):
        kit.use("plain", (0.8, 0.8, 0.77))
        for z in (p.FRONT - 4.0, p.BACK + 4.0):
            for x in np.arange(x0 + 2.0, x1, 9.0 if near else 27.0):
                kit.add([(x, p.TOP + 0.02, z + 0.07), (x + 3, p.TOP + 0.02, z + 0.07), (x + 3, p.TOP + 0.02, z - 0.07),
                         (x, p.TOP + 0.02, z - 0.07)], [[0, 1, 2, 3]], [(0, 0), (3, 0), (3, 0.1), (0, 0.1)])
    _barrier(kit, x0, x1, near)
    if near:
        _streaks(kit, x0, x1)


def _streaks(kit, x0, x1):
    """What water has left on the edge below the gaps of its parapet: dark
    runs, and white ones of lime at the joints."""
    rng = np.random.default_rng(77)
    kit.density = 0.0
    spots = [(x + rng.normal(0.0, 0.5), True) for x in np.arange(x0 + p.SPAN, x1 - 1.0, p.SPAN) for _ in range(3)]
    spots += [(rng.uniform(x0 + 8.0, x1 - 8.0), False) for _ in range(70)]
    levels = [(p.PARAPET - 0.02, 0.076), (p.LOW + p.BEAM + 0.2, 0.0), (p.LOW + p.BEAM - 0.09, 0.05)]
    for n, (x, lime) in enumerate(spots):
        wide = rng.uniform(0.03, 0.14)
        tone = rng.uniform(0.84, 0.92) if lime else rng.uniform(0.46, 0.62)
        kit.use("concrete", (tone, tone, tone * 0.97))
        down = rng.uniform(0.3, 1.0)
        rows = []
        for k, (y, back) in enumerate(levels):
            if k == 1 and down < 0.75:
                # It dries up half way.
                y = p.PARAPET - (p.PARAPET - y) * down / 0.75
                back = 0.076 * (1.0 - down / 0.75)
            half = wide * (1.0 - 0.35 * k) / 2
            at = p.FRONT - back + 0.003 + 0.0004 * (n % 5)
            rows.append([(x + half, y, at), (x - half, y, at)])
            if k == 1 and down < 0.75:
                break
        kit.surface(rows)


def _barrier(kit, x0, x1, near):
    """The wall against noise: posts, folded sheet below, panes above, and
    every few fields one in the colour of the ground."""
    step = 3.0
    count = round((x1 - x0) / step)
    for z, s in ((p.FRONT - 0.22, 1), (p.BACK + 0.22, -1)):
        if not near:
            with kit.light(0.3):
                kit.use("sheet", (0.58, 0.63, 0.62))
                kit.box((x0, p.PARAPET, z - 0.05), (x1, p.BARRIER, z + 0.05), 0.0, 1)
            continue
        for i in range(count):
            a, c = x0 + i * step, x0 + (i + 1) * step
            with kit.light(3.0 if s > 0 else 1.0):
                if i % 6 == 2:
                    kit.use("sheet", (0.72, 0.72, 0.7), "accent")
                else:
                    kit.use("sheet", (0.58, 0.63, 0.62)).shade(0.06)
                kit.box((a + 0.06, p.PARAPET, z - 0.04), (c - 0.06, p.PARAPET + 1.25, z + 0.04), 0.0, 0)
            with kit.light(0.0):
                kit.use("plain", (0.5, 0.0, 0.0), "glass")
                for face in ([(a, 1), (c, 1), (c, 1), (a, 1)], [(c, -1), (a, -1), (a, -1), (c, -1)]):
                    kit.add([(x, y, z + d * 0.012) for (x, d),
                             y in zip(face, (p.PARAPET + 1.3, p.PARAPET + 1.3, p.BARRIER - 0.08,
                                                                              p.BARRIER - 0.08))],
                            [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
        with kit.light(0.0):
            kit.use("steel", (0.44, 0.48, 0.48))
            for i in range(count + 1):
                kit.box((x0 + i * step - 0.07, p.PARAPET - 0.1, z - 0.09), (x0 + i * step + 0.07, p.BARRIER, z + 0.09),
                        0.0, 1)
            for y in (p.PARAPET + 1.25, p.BARRIER - 0.1):
                kit.box((x0, y, z - 0.06), (x1, y + 0.1, z + 0.06), 0.0, 0)


def drains(kit, x, side=1):
    """A pipe from the deck down the side of a near pier."""
    kit.density = 0.0
    kit.use("steel", GUTTER)
    z = p.ROWS[0] - 0.2
    at = x + side * (p.PIER[0] + 0.11)
    kit.tube([(x + side * 1.95, p.LOW + 0.9, z), (x + side * 1.95, 6.0, z), (x + side * 1.75, 5.6, z),
              (at + side * 0.1, 4.75, z),
              (at, 4.45, z), (at, 0.5, z), (at + side * 0.14, 0.28, z)], 0.075, 8)
    for y in (4.1, 2.5, 0.9):
        kit.box((at - 0.1, y, z - 0.1), (at + 0.1, y + 0.06, z + 0.1), 0.0)
    kit.use("iron", (0.6, 0.6, 0.6))
    kit.box((at - 0.1 + side * 0.15, -0.03, z - 0.2), (at + 0.3 * side + side * 0.15, 0.0, z + 0.2), 0.0)


def tube_case(kit, long=2.4):
    """What two tubes lie in, on two wires. Hangs from the origin."""
    kit.density = 0.0
    kit.use("steel", (0.55, 0.57, 0.57))
    for s in (-1, 1):
        kit.tube([(s * long * 0.35, 0.0, 0.0), (s * long * 0.35, -0.3, 0.0)], 0.01, 3)
    kit.box((-long / 2, -0.38, -0.11), (long / 2, -0.3, 0.11), 0.01, 0)


def tubes(kit, long=2.4):
    """The two tubes of a case. They go into a kit of their own, for lamps in
    the materials of things are all warm."""
    kit.density = 0.0
    kit.use("plain", (1.0, 1.0, 1.0))
    for s in (-1, 1):
        kit.box((-long / 2 + 0.06, -0.425, s * 0.055 - 0.022), (long / 2 - 0.06, -0.38, s * 0.055 + 0.022), 0.0, 0)


def sodium(kit):
    """A lamp on a short arm, as they hang on the piers. The wall is at z 0."""
    kit.density = 0.0
    kit.use("steel", GUTTER)
    kit.box((-0.1, -0.22, 0.0), (0.1, 0.1, 0.03), 0.006)
    kit.tube([(0.0, 0.0, 0.02), (0.0, 0.1, 0.3), (0.0, 0.1, 0.55)], 0.032, 6)
    kit.use("steel", (0.4, 0.42, 0.42))
    kit.solid([(-0.17, 0.02, 0.5), (0.17, 0.02, 0.5), (0.13, 0.0, 1.08), (-0.13, 0.0, 1.08), (-0.12, 0.15, 0.52),
               (0.12, 0.15, 0.52),
               (0.08, 0.1, 1.04), (-0.08, 0.1, 1.04)],
              [[0, 1, 2, 3], [7, 6, 5, 4], [4, 5, 1, 0], [5, 6, 2, 1], [6, 7, 3, 2], [7, 4, 0, 3]], 0.01)
    kit.use("plain", (1.0, 0.72, 0.4), "lamp")
    kit.box((-0.11, -0.03, 0.56), (0.11, 0.02, 1.02), 0.0)
