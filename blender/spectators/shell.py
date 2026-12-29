# SPDX-License-Identifier: GPL-2.0-or-later
"""The triangles a person who watches is made of: tubes around the bones that lie
on the sculpted surface, laid out flat by themselves. What they are too coarse
for is caught in pictures, see atlas.py.

Every tube is there three times, on the same points: with all of them, for a
camera close by; with every other point of its main rings only, for a match;
and with fewer of those rings, for a match before a full house."""
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from frame import INDEX, unit


class Solid:
    """A detailed surface to lay triangles on and to read normals from."""

    def __init__(self, v, f):
        self.v = np.asarray(v, float)
        t = []
        f = np.asarray(f, int)
        if f.shape[1] == 4:
            whole = f[:, 3] >= 0
            t = np.concatenate([f[:, :3], f[whole][:, [0, 2, 3]]])
        else:
            t = f
        self.t = t
        a, b, c = (self.v[t[:, i]] for i in range(3))
        k = np.cross(b - a, c - a)
        n = np.zeros_like(self.v)
        for i in range(3):
            np.add.at(n, t[:, i], k)
        self.n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)
        self.tree = BVHTree.FromPolygons([tuple(p) for p in self.v.tolist()], t.tolist())
        ## How open each vertex lies, from 0 to 1. See atlas.shades.
        self.open = np.ones(len(self.v))

    def outermost(self, middle, direction, far=.6):
        """Where a ray that comes in from outside towards `middle` hits."""
        d = unit(direction)
        p, n, i, _ = self.tree.ray_cast(Vector(middle + d * far), Vector(-d), far * 1.02)
        return None if p is None else np.array(p)

    def share(self, i, p):
        """How much each corner of triangles `i` counts at points `p`."""
        a, b, c = (self.v[self.t[i, k]] for k in range(3))
        u, v, w = b - a, c - a, p - a
        uu, uv, vv = (u * u).sum(1), (u * v).sum(1), (v * v).sum(1)
        wu, wv = (w * u).sum(1), (w * v).sum(1)
        d = uu * vv - uv * uv + 1e-20
        s, t = (vv * wu - uv * wv) / d, (uu * wv - uv * wu) / d
        return np.clip(np.stack([1 - s - t, s, t], 1), 0, 1)

    def read(self, values, i, p):
        k = self.share(i, p)
        return sum(values[self.t[i, j]] * k[:, j, None] for j in range(3))


class Shell:
    """A strip of triangles: rings of points one after the other."""

    def __init__(self, name, part, solid, box):
        self.name, self.part, self.solid = name, part, solid
        ## The piece of the picture it is laid out in: left, bottom, width,
        ## height, from 0 to 1.
        self.box = box
        self.v, self.n, self.uv, self.bones = [], [], [], []
        ## The triangles close by, the few seen from far away, and the least
        ## that still make a person.
        self.t, self.far, self.least = [], [], []

    def ring(self, middle, front, side, angles, v, weights, swell=1.0, size=None, u=None):
        """Points around `middle`: at angle 0 along `front`, at a quarter turn
        along `side`. They lie on the surface, `swell` times as far out, or
        `size` metres out without looking. `weights(point)` gives
        [(bone, share), ...]. The last point is the first one again if the
        angles go all around. Returns the numbers of its points."""
        start = len(self.v)
        middle = np.asarray(middle, float)
        first, last = angles[0], angles[-1]
        for k, a in enumerate(angles):
            d = np.asarray(front, float) * np.cos(a) + np.asarray(side, float) * np.sin(a)
            if size is None:
                p = self.solid.outermost(middle, d)
                if p is None:
                    p = middle + d * .02
                p = middle + (p - middle) * swell
            else:
                s = size(a) if callable(size) else size
                p = middle + d * s
            self.v.append(p)
            self.uv.append([(a - first) / (last - first) if u is None else u[k], v])
            self.bones.append(weights(p) if callable(weights) else weights)
        return list(range(start, len(self.v)))

    def point(self, p, uv, weights):
        self.v.append(np.asarray(p, float))
        self.uv.append(uv)
        self.bones.append(weights)
        return len(self.v) - 1

    def join(self, a, b, into=None):
        """Triangles between two rings of the same length, for `t` if nothing
        else is said."""
        for i in range(len(a) - 1):
            self.quad(a[i], a[i + 1], b[i + 1], b[i], into)

    def quad(self, a, b, c, d, into=None):
        """Cut along the shorter way across."""
        into = self.t if into is None else into
        p = [self.v[i] for i in (a, b, c, d)]
        if np.linalg.norm(p[0] - p[2]) <= np.linalg.norm(p[1] - p[3]):
            into += [[a, b, c], [a, c, d]]
        else:
            into += [[a, b, d], [b, c, d]]

    def tube(self, rings, few=None):
        """Joins rings one after the other. Each is a pair: the numbers of its
        points, and 0, or 1 if it is a main ring, or 2 if it is one of the least
        as well, or 3 if it is only that. Where the others lie in the picture follows from how far they
        are between the main ones. `few` says which points of a ring the least
        need, if not every other."""
        for (a, _), (b, _) in zip(rings, rings[1:]):
            self.join(a, b)
        main = [k for k, (_, m) in enumerate(rings) if m in (1, 2)]
        middles = np.array([np.mean([self.v[i] for i in r], 0) for r, _ in rings])
        for j, k in zip(main, main[1:]):
            self.join(rings[j][0][::2], rings[k][0][::2], self.far)
            way = np.r_[0, np.cumsum(np.linalg.norm(np.diff(middles[j:k + 1], axis=0), axis=1))]
            low, high = self.uv[rings[j][0][0]][1], self.uv[rings[k][0][0]][1]
            for m in range(j + 1, k):
                for i in rings[m][0]:
                    self.uv[i][1] = low + (high - low) * way[m - j] / way[-1]
        few = few or list(range(0, len(rings[0][0]), 2))
        least = [[r[i] for i in few] for r, m in rings if m in (2, 3)]
        for a, b in zip(least, least[1:]):
            self.join(a, b, self.least)

    def close(self, ring, p, v, weights, least=True):
        """Ends a tube in a point, which is there once for every triangle: the
        picture has a whole line for it."""
        n = len(ring) - 1
        u = [self.uv[i][0] for i in ring]
        for k in range(n):
            self.t.append([ring[k], ring[k + 1],
                           self.point(p, [(u[k] + u[k + 1]) / 2, v], weights)])
        for k in range(0, n, 2):
            self.far.append([ring[k], ring[k + 2], self.point(p, [u[k + 1], v], weights)])
            if least:
                self.least.append(self.far[-1])

    def finish(self):
        """Normals that fit the surface, triangles that look outwards, and
        tangents."""
        v, t = np.array(self.v), np.array(self.t)
        far, least = (np.array(q, int).reshape(-1, 3) for q in (self.far, self.least))
        a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
        k = np.cross(b - a, c - a)
        t = t[np.linalg.norm(k, axis=1) > 1e-9]
        a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
        k = np.cross(b - a, c - a)
        middle = (a + b + c) / 3
        near = np.array([np.array(self.solid.tree.find_nearest(Vector(p))[1]) for p in middle])
        # The whole strip runs one way round: all or none are turned.
        if ((k * near).sum(1) > 0).sum() * 2 < len(t):
            t, far, least = t[:, ::-1], far[:, ::-1], least[:, ::-1]
            k = -k
        # Points in the same place share a normal, across the cut as well.
        key = np.round(v * 5000).astype(int)
        _, back = np.unique(key, axis=0, return_inverse=True)
        back = back.ravel()
        n = np.zeros((back.max() + 1, 3))
        for i in range(3):
            e = v[t[:, (i + 1) % 3]] - v[t[:, i]]
            f = v[t[:, (i + 2) % 3]] - v[t[:, i]]
            angle = np.arccos(np.clip((e * f).sum(1) / (np.linalg.norm(e, axis=1)
                                      * np.linalg.norm(f, axis=1) + 1e-12), -1, 1))
            np.add.at(n, back[t[:, i]], unit_rows(k) * angle[:, None])
        n = unit_rows(n)[back]
        x, y, w, h = self.box
        uv = np.array(self.uv, float) * [w, h] + [x, y]
        tangent, sign = tangents(v, n, uv, t)
        # Some points are only there for those far away.
        lost = np.linalg.norm(tangent, axis=1) < .5
        if lost.any():
            tangent[lost] = tangents(v, n, uv, np.concatenate([far, least]))[0][lost]
        self.v, self.t, self.far, self.least, self.n, self.uv = v, t, far, least, n, uv
        self.tangent, self.sign = tangent, sign
        return self


def unit_rows(a):
    return a / (np.linalg.norm(a, axis=1, keepdims=True) + 1e-12)


def tangents(v, n, uv, t):
    """(tangent, sign) for every vertex, for pictures whose first row is the
    top one: the second direction runs up in the picture."""
    e1, e2 = v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]
    d1, d2 = uv[t[:, 1]] - uv[t[:, 0]], uv[t[:, 2]] - uv[t[:, 0]]
    det = d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]
    det = np.where(np.abs(det) < 1e-12, 1e-12, det)[:, None]
    along = (e1 * d2[:, 1:] - e2 * d1[:, 1:]) / det
    up = (e2 * d1[:, :1] - e1 * d2[:, :1]) / det
    a, b = np.zeros_like(v), np.zeros_like(v)
    size = np.linalg.norm(np.cross(e1, e2), axis=1, keepdims=True)
    for i in range(3):
        np.add.at(a, t[:, i], unit_rows(along) * size)
        np.add.at(b, t[:, i], unit_rows(up) * size)
    a = unit_rows(a - n * (a * n).sum(1, keepdims=True))
    sign = np.where((np.cross(n, a) * b).sum(1) < 0, -1.0, 1.0)
    return a, sign


def mirror(shell_, name=None):
    """The same strip on the right side of the body, with the same picture."""
    other = Shell(name or shell_.name, shell_.part, shell_.solid, shell_.box)
    flip = np.array([-1.0, 1, 1])
    other.v, other.n = shell_.v * flip, shell_.n * flip
    other.tangent, other.sign = shell_.tangent * flip, -shell_.sign
    other.uv, other.t = shell_.uv, shell_.t[:, ::-1]
    other.far, other.least = shell_.far[:, ::-1], shell_.least[:, ::-1]
    other.bones = [[(b[:-2] + '_R' if b.endswith('_L') else b, k) for b, k in w]
                   for w in shell_.bones]
    return other


def together(shells):
    """One mesh of several strips: a dictionary of channels, and three sets of
    triangles: those close by, those far away and the least."""
    out = dict(position=[], normal=[], tangent=[], uv=[], bones=[], weight=[], part=[])
    sets, start = ([], [], []), 0
    for s in shells:
        out['position'].append(s.v)
        out['normal'].append(s.n)
        out['tangent'].append(np.c_[s.tangent, s.sign])
        out['uv'].append(np.c_[s.uv[:, 0], 1 - s.uv[:, 1]])
        two, share = [], []
        for w in s.bones:
            w = sorted(w, key=lambda q: -q[1])[:2]
            total = sum(k for _, k in w)
            two.append([INDEX[w[0][0]], INDEX[w[-1][0]]])
            share.append(w[0][1] / total if len(w) > 1 else 1.0)
        out['bones'].append(np.array(two))
        out['weight'].append(np.array(share))
        out['part'].append(np.full(len(s.v), s.part))
        for found, some in zip(sets, (s.t, s.far, s.least)):
            found.append(some + start)
        start += len(s.v)
    return {k: np.concatenate(v) for k, v in out.items()}, [np.concatenate(q) for q in sets]
