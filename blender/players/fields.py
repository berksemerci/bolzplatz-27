# SPDX-License-Identifier: GPL-2.0-or-later
"""Sculpting with distance fields.

A `Field` is a fine grid of numbers that say how far each point is from a
surface: negative inside, positive outside. Shapes are melted into it, cut
out of it, pushed out and engraved, and OpenVDB turns the result into a mesh.

Everything is in metres. While we sculpt, a figure stands with y up, looks
along +z and has its left side at +x. `anatomy.to_game` turns the finished
meshes to the axes of the game.
"""
import numpy as np
import openvdb

F32 = np.float32


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bump(x, width):
    """A bell of height 1 around 0."""
    return np.exp(-(x * x) / (width * width))


def smin(a, b, k):
    """The smaller of two distances, with the crease rounded over `k`."""
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(0, k - np.abs(a - b)) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smax(a, b, k):
    return -smin(-a, -b, k)


def turn(ax=0.0, ay=0.0, az=0.0):
    """A rotation about x, then z, then y, as a 3x3 matrix."""
    c, s = np.cos, np.sin
    x = np.array([[1, 0, 0], [0, c(ax), -s(ax)], [0, s(ax), c(ax)]])
    y = np.array([[c(ay), 0, s(ay)], [0, 1, 0], [-s(ay), 0, c(ay)]])
    z = np.array([[c(az), -s(az), 0], [s(az), c(az), 0], [0, 0, 1]])
    return y @ x @ z


# --- shapes: functions of x, y, z with the box they fill in `lo` and `hi` ---

def ellipsoid(centre, radii, rotation=None):
    c, r = np.array(centre, float), np.broadcast_to(np.array(radii, float), 3)
    extent = r if rotation is None else np.sqrt(((rotation * r) ** 2).sum(1))

    def f(x, y, z):
        q = [x - c[0], y - c[1], z - c[2]]
        if rotation is not None:
            q = [sum(q[j] * rotation[j, i] for j in range(3)) for i in range(3)]
        k0 = np.sqrt(sum((q[i] / r[i]) ** 2 for i in range(3)))
        k1 = np.sqrt(sum((q[i] / r[i] ** 2) ** 2 for i in range(3))) + 1e-9
        return k0 * (k0 - 1) / k1

    f.lo, f.hi = c - extent, c + extent
    return f


def capsule(a, b, r0, r1=None):
    """A round rod from `a` to `b` whose radius goes from `r0` to `r1`."""
    a, b = np.array(a, float), np.array(b, float)
    r1 = r0 if r1 is None else r1
    d = b - a
    length2 = max(float(d @ d), 1e-12)

    def f(x, y, z):
        t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / length2, 0, 1)
        away = np.sqrt((x - a[0] - d[0] * t) ** 2 + (y - a[1] - d[1] * t) ** 2
                       + (z - a[2] - d[2] * t) ** 2)
        return away - (r0 + (r1 - r0) * t)

    m = max(r0, r1)
    f.lo, f.hi = np.minimum(a, b) - m, np.maximum(a, b) + m
    return f


def spline(points, steps=6):
    """A smooth curve through points of any number of columns (Catmull-Rom)."""
    p = np.array(points, float)
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(q) - 2):
        for t in np.arange(steps) / steps:
            out.append(0.5 * (2 * q[i] + (q[i + 1] - q[i - 1]) * t
                              + (2 * q[i - 1] - 5 * q[i] + 4 * q[i + 1] - q[i + 2]) * t * t
                              + (3 * q[i] - q[i - 1] - 3 * q[i + 1] + q[i + 2]) * t ** 3))
    return np.array(out + [p[-1]])


def tube(points, steps=6):
    """A bent rod of changing thickness through points [x, y, z, radius]."""
    q = spline(points, steps) if steps > 1 else np.array(points, float)
    parts = [capsule(a[:3], b[:3], a[3], b[3]) for a, b in zip(q[:-1], q[1:])]

    def f(x, y, z):
        d = None
        for part in parts:
            e = part(x, y, z)
            d = e if d is None else np.minimum(d, e)
        return d

    f.lo = np.min([p.lo for p in parts], 0)
    f.hi = np.max([p.hi for p in parts], 0)
    return f


def pillar(sections, x=0.0, z=0.0, steps=6):
    """A limb that stands upright around the line through `x` and `z`, from
    what a tape and callipers find: each row has a height, how far the skin is
    from the line to -x, +x, +z and -z there, and how square the section is
    (2 for an ellipse). Rows go upwards."""
    q = spline(sections, steps)

    def f(px, py, pz):
        a, b, front, back, square = (np.interp(py, q[:, 0], q[:, i]) for i in range(1, 6))
        u, w = px - x, pz - z
        ax = np.abs(u) / np.where(u < 0, a, b)
        az = np.abs(w) / np.where(w < 0, back, front)
        r = (ax ** square + az ** square + 1e-9) ** (1 / square)
        d = (r - 1) * np.sqrt(u * u + w * w + 1e-9) / np.maximum(r, .3)
        return np.maximum(d, np.maximum(q[0, 0] - py, py - q[-1, 0]))

    most = q[:, 1:5].max(0)
    f.lo = np.array([x - most[0], q[0, 0], z - most[3]])
    f.hi = np.array([x + most[1], q[-1, 0], z + most[2]])
    return f


class Field:
    """A block of the world as a grid of distances.

    With `mirror` only the half at x >= 0 is worked out; `mesh` adds the other.
    """

    def __init__(self, lo, hi, cell, mirror=False):
        self.cell, self.mirror = cell, mirror
        lo, hi = np.array(lo, float), np.array(hi, float)
        if mirror:
            lo[0] = -3 * cell
        self.lo = np.round(lo / cell) * cell
        self.n = np.ceil((hi - self.lo) / cell).astype(int) + 1
        self.axes = [(self.lo[i] + np.arange(self.n[i]) * cell).astype(F32) for i in range(3)]
        self.d = np.full(self.n, 0.05, F32)

    def window(self, f, margin):
        """The part of the grid that a shape can touch."""
        if not hasattr(f, 'lo'):
            return (slice(None),) * 3
        a = np.floor((f.lo - margin - self.lo) / self.cell).astype(int)
        b = np.ceil((f.hi + margin - self.lo) / self.cell).astype(int) + 1
        a, b = np.clip(a, 0, self.n), np.clip(b, 0, self.n)
        return tuple(slice(a[i], b[i]) for i in range(3))

    def grid(self, w=(slice(None),) * 3):
        x, y, z = self.axes
        return x[w[0]][:, None, None], y[w[1]][None, :, None], z[w[2]][None, None, :]

    def add(self, f, k=0.0, margin=0.012):
        """Melts a shape in, with a fillet of `k` where it meets the rest."""
        w = self.window(f, 2 * k + margin)
        g = self.grid(w)
        if all(q.size for q in g):
            self.d[w] = smin(self.d[w], f(*g).astype(F32), k)
        return self

    def cut(self, f, k=0.0, margin=0.012):
        w = self.window(f, 2 * k + margin)
        g = self.grid(w)
        if all(q.size for q in g):
            self.d[w] = smax(self.d[w], -f(*g).astype(F32), k)
        return self

    def clip(self, f, k=0.0):
        """Keeps only what is inside `f`."""
        self.d = smax(self.d, f(*self.grid()).astype(F32), k)
        return self

    def push(self, f, margin=0.02):
        """Moves the surface outwards by `f` metres."""
        w = self.window(f, margin)
        self.d[w] -= f(*self.grid(w)).astype(F32)
        return self

    def brush(self, centre, radii, amount):
        """A soft sculpting brush: raises the surface around `centre` by
        `amount`, or dents it if that is negative."""
        c = np.array(centre, float)
        r = np.broadcast_to(np.array(radii, float), 3)

        def f(x, y, z):
            return amount * np.exp(-((x - c[0]) / r[0]) ** 2 - ((y - c[1]) / r[1]) ** 2
                                   - ((z - c[2]) / r[2]) ** 2)

        f.lo, f.hi = c - 2.6 * r, c + 2.6 * r
        return self.push(f, 0)

    def groove(self, points, width, steps=8):
        """A ridge along a curve through points [x, y, z, height]; a negative
        height makes a groove."""
        q = spline(points, steps)

        def f(x, y, z):
            best = np.full(np.broadcast_shapes(x.shape, y.shape, z.shape), 1e9, F32)
            height = 0
            for a, b in zip(q[:-1], q[1:]):
                d = b[:3] - a[:3]
                t = ((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / max(d @ d, 1e-12)
                t = np.clip(t, 0, 1)
                e = ((x - a[0] - d[0] * t) ** 2 + (y - a[1] - d[1] * t) ** 2
                     + (z - a[2] - d[2] * t) ** 2)
                nearer = e < best
                best = np.where(nearer, e, best)
                height = np.where(nearer, a[3] + (b[3] - a[3]) * t, height)
            return height * np.exp(-best / (width * width))

        f.lo = q[:, :3].min(0) - 2.6 * width
        f.hi = q[:, :3].max(0) + 2.6 * width
        return self.push(f, 0)

    def soften(self, passes=2):
        """Evens out small steps in everything sculpted so far."""
        for _ in range(passes):
            for axis in range(3):
                d = np.moveaxis(self.d, axis, 0)
                d[1:-1] = (d[:-2] + 2 * d[1:-1] + d[2:]) * 0.25
        return self

    def at(self, points):
        """Distances at any points, read between the grid lines."""
        q = np.array(points, float)
        if self.mirror:
            q[:, 0] = np.abs(q[:, 0])
        u = (q - self.lo) / self.cell
        c = np.clip(u, 0, self.n - 1.001)
        i = np.clip(c.astype(int), 0, self.n - 2)
        f = c - i
        out = 0
        for a in (0, 1):
            for b in (0, 1):
                for e in (0, 1):
                    out = out + (self.d[i[:, 0] + a, i[:, 1] + b, i[:, 2] + e]
                                 * (f[:, 0] if a else 1 - f[:, 0])
                                 * (f[:, 1] if b else 1 - f[:, 1])
                                 * (f[:, 2] if e else 1 - f[:, 2]))
        return out + np.linalg.norm(u - c, axis=1) * self.cell

    def normals(self, q, e=0.002):
        n = np.stack([self.at(q + np.eye(3)[k] * e) - self.at(q - np.eye(3)[k] * e)
                      for k in range(3)], 1)
        return unit(n)

    def drop(self, q, height=0.0, rounds=10):
        """Moves points along the field until they are `height` above the
        surface."""
        for _ in range(rounds):
            q = q + self.normals(q) * (height - self.at(q))[:, None] * 0.9
        return q

    def copy_of(self, d):
        """The same grid with other distances in it."""
        other = object.__new__(Field)
        other.__dict__.update(self.__dict__)
        other.d = d
        return other

    def mesh(self):
        """(vertices, faces) of the surface; faces look outwards."""
        d, lo = self.d, self.lo.copy()
        if self.mirror:
            d = np.concatenate([d[:3:-1], d[3:]], 0)
            lo[0] = -(self.n[0] - 4) * self.cell
        band = 4 * self.cell
        grid = openvdb.FloatGrid(band)
        grid.copyFromArray(np.clip(d, -band, band).astype(np.float64))
        grid.gridClass = openvdb.GridClass.LEVEL_SET
        v, _, quads = grid.convertToPolygons(0.0, 0.0)
        v = v.astype(float) * self.cell + lo
        a, b, c = v[quads[:, 0]], v[quads[:, 1]], v[quads[:, 2]]
        if np.einsum('ij,ij->', a - v.mean(0), np.cross(b - a, c - a)) < 0:
            quads = quads[:, ::-1]
        return v, quads.astype(int)


def unit(v):
    return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)


def _hash(i, j, k, seed):
    n = (i * 374761393 + j * 668265263 + k * 2147483647 + seed * 1274126177) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffff) / 65535.0


def noise(x, y, z, seed=0):
    """Soft random values from 0 to 1 that change over a distance of about 1."""
    x, y, z = np.broadcast_arrays(x, y, z)
    i, j, k = (np.floor(q).astype(np.int64) for q in (x, y, z))
    f = [x - i, y - j, z - k]
    f = [q * q * (3 - 2 * q) for q in f]
    out = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                out = out + (_hash(i + a, j + b, k + c, seed)
                             * (f[0] if a else 1 - f[0]) * (f[1] if b else 1 - f[1])
                             * (f[2] if c else 1 - f[2]))
    return out
