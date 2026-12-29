# SPDX-License-Identifier: GPL-2.0-or-later
"""What runs along a stand, whether that is straight, meets at a right angle or
goes around a corner. It is drawn along a `Run`: from `t` = 0 to 1 it leads
along the stand, for any distance from the cage.
"""

import numpy as np

from kit import unit


class Run:
    """A way along a stand: `at` gives a point for `t` and a distance from the
    cage, `out` the way that leads away from the pitch there."""

    def __init__(self, at, out, cuts, long):
        self.at, self.out, self.cuts, self.long = at, out, cuts, long

    def stops(self, cuts=None, t0=0.0, t1=1.0):
        return np.linspace(t0, t1, (cuts or self.cuts) + 1)


def straight(x0, x1):
    long = x1 - x0
    return Run(lambda t, y: (x0 + long * t, y), lambda t: (0.0, 1.0), max(1, round(long / 2.2)),
               lambda y: long)


def around(cuts=12):
    a = np.pi / 2
    return Run(lambda t, y: (y * np.sin(a * t), y * np.cos(a * t)),
               lambda t: (np.sin(a * t), np.cos(a * t)), cuts, lambda y: a * y)


def legs(cuts=2):
    """The two sides of an angular wedge, which meet on the diagonal."""
    return [Run(lambda t, y: (t * y, y), lambda t: (0.0, 1.0), cuts, lambda y: y),
            Run(lambda t, y: (y, (1 - t) * y), lambda t: (1.0, 0.0), cuts, lambda y: y)]


def band(s, run, p, q, grain=0, back=False, rise=1, cuts=None, t0=0.0, t1=1.0):
    """A sheet between two lines along the stand, each (distance, height). It is
    seen from the pitch or from above, or with `back` from the other side. Its
    grain runs along the stand (0) or across it (1)."""
    ts = run.stops(cuts, t0, t1)
    rows, uv = [], []
    for k in np.linspace(0, 1, rise + 1):
        y, z = p[0] + (q[0] - p[0]) * k, p[1] + (q[1] - p[1]) * k
        rows.append([(*run.at(t, y), z) for t in ts])
        across = k * np.hypot(q[0] - p[0], q[1] - p[1])
        uv.append([(run.long(y) * t, across)[::-1 if grain else 1] for t in ts])
    s.grid(rows, uv, flip=back)


def bar(s, run, y0, y1, z0, z1, chamfer=0.004, cuts=None, t0=0.0, t1=1.0, caps=False):
    """A bar along the stand, from one distance and height to the other."""
    c = min(chamfer, (y1 - y0) * 0.35, (z1 - z0) * 0.35)
    sides = [((y0 + c, z1), (y1 - c, z1), (0, 1)), ((y1, z1 - c), (y1, z0 + c), (1, 0)),
             ((y1 - c, z0), (y0 + c, z0), (0, -1)), ((y0, z0 + c), (y0, z1 - c), (-1, 0))]
    ts = run.stops(cuts, t0, t1)
    points, normals, uvs, faces = [], [], [], []
    wide = (y1 - y0, z1 - z0)
    for t in ts:
        out = np.array((*run.out(t), 0.0))
        for k, (p, q, n) in enumerate(sides):
            for j, (y, z) in enumerate((p, q)):
                points.append((*run.at(t, y), z))
                normals.append(out * n[0] + np.array((0, 0, n[1])))
                uvs.append((run.long((y0 + y1) / 2) * t, k * 0.31 + j * wide[k % 2]))
    for i in range(len(ts) - 1):
        o, p = i * 8, (i + 1) * 8
        for k in range(4):
            faces.append((p + 2 * k, p + 2 * k + 1, o + 2 * k + 1, o + 2 * k))
            if c > 0:
                m, n = 2 * k + 1, (2 * k + 2) % 8
                faces.append((p + m, p + n, o + n, o + m))
    s.add(points, normals, uvs, faces)
    if caps:
        for t, way in ((t0, -1), (t1, 1)):
            out = run.out(t)
            along = np.array((out[1], -out[0], 0.0)) * way
            loop = [(*run.at(t, y), z) for y, z in ((y0, z0), (y1, z0), (y1, z1), (y0, z1))]
            s.add(loop, [along] * 4, [(p[2], 0.1 * k) for k, p in enumerate(loop)],
                  [(0, 1, 2, 3) if way > 0 else (3, 2, 1, 0)])


def pipe(s, run, y, z, radius, sides=6, cuts=None, t0=0.0, t1=1.0, caps=False):
    s.tube([(*run.at(t, y), z) for t in run.stops(cuts, t0, t1)], radius, sides, caps)


def slab(s, run, t0, t1, y0, y1, top, thick, gap=0.006):
    """A board cut to fit between two ways across the stand."""
    g0, g1 = gap / max(run.long(y0), 0.1), gap / max(run.long(y1), 0.1)
    corners = [np.array((*run.at(t, y), 0.0)) for t, y in
               ((t0 + g0, y0), (t1 - g0, y0), (t1 - g1, y1), (t0 + g1, y1))]
    up, points, normals, uvs, faces = np.array((0, 0, 1.0)), [], [], [], []

    def face(loop, normal, uv):
        o = len(points)
        points.extend(loop)
        normals.extend([normal] * 4)
        uvs.extend(uv)
        faces.append((o, o + 1, o + 2, o + 3))

    long = np.linalg.norm(corners[2] - corners[3])
    flat = [(0, 0), (long, 0), (long, y1 - y0), (0, y1 - y0)]
    face([c + up * top for c in corners], up, flat)
    face([c + up * (top - thick) for c in corners[::-1]], -up, flat)
    for i in range(4):
        a, b = corners[i], corners[(i + 1) % 4]
        long = np.linalg.norm(b - a)
        way = unit(np.cross(b - a, up))
        face([a + up * (top - thick), b + up * (top - thick), b + up * top, a + up * top], way,
             [(0, 0), (long, 0), (long, thick), (0, thick)])
    s.add(points, normals, uvs, faces)
