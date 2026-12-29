# SPDX-License-Identifier: GPL-2.0-or-later
"""What people wear on a day at the pitch, sculpted in the pose the meshes are
bound in: hips and knees half bent. Each function returns the pieces of one
outfit: a detailed surface, and how it is painted.

A paint function takes points on the surface and returns four numbers for
each: red, green, blue, and how much of the colour comes from the game. Where
that is 1 the first three say how bright the cloth is there, as part of its
colour; where it is 0 they are a colour of their own, like that of a zip.
"""
import numpy as np

import frame as K
from fields import F32, Field, capsule, ellipsoid, noise, smoothstep

CELL = .0030


def lofted(rows):
    """A body of rounded slices: rows of (height, half as wide, half as deep,
    how far forward, how square)."""
    r = np.array(rows, float)

    def f(x, y, z):
        def at(i):
            return np.interp(y, r[:, 0], r[:, i])
        a, b, c, e = at(1), at(2), at(3), at(4)
        q = (np.abs(x / a) ** e + np.abs((z - c) / b) ** e) ** (1 / e)
        d = (q - 1) * np.minimum(a, b)
        # Above and below it ends flat.
        return np.maximum(d, np.maximum(r[0, 0] - y, y - r[-1, 0]))

    f.lo = np.array([-r[:, 1].max(), r[0, 0], (r[:, 3] - r[:, 2]).min()])
    f.hi = np.array([r[:, 1].max(), r[-1, 0], (r[:, 3] + r[:, 2]).max()])
    return f


class Bones:
    """Places along bones that follow each other: how far along, how far off,
    and at which angle."""

    def __init__(self, points, front):
        self.p = np.array(points, float)
        self.front = np.array(front, float)
        d = np.linalg.norm(np.diff(self.p, axis=0), axis=1)
        self.s = np.r_[0, np.cumsum(d)]

    def __call__(self, q):
        best = np.full(len(q), 1e9)
        s, angle = np.zeros(len(q)), np.zeros(len(q))
        last = len(self.p) - 2
        for i in range(last + 1):
            a, b = self.p[i], self.p[i + 1]
            d = b - a
            t = (q - a) @ d / (d @ d)
            t = np.clip(t, 0 if i else -9, 1 if i < last else 9)
            off = q - a - t[:, None] * d
            e = np.linalg.norm(off, axis=1)
            up = K.unit(self.front - d * (self.front @ d) / (d @ d))
            side = np.cross(K.unit(d), up)
            m = e < best
            s[m] = (self.s[i] + t * np.linalg.norm(d))[m]
            angle[m] = np.arctan2(off @ side, off @ up)[m]
            best[m] = e[m]
        return s, best, angle


def near_surface(g, f, band=.022):
    """Pushes the surface out by `f(points)`, worked out only near it."""
    m = np.abs(g.d) < band
    x, y, z = np.meshgrid(*g.axes, indexing='ij', sparse=True)
    p = np.stack([np.broadcast_to(q, g.d.shape)[m] for q in (x, y, z)], 1).astype(float)
    g.d[m] -= f(p).astype(F32)
    return g


def rough(p, size, seed):
    return noise(p[:, 0] / size, p[:, 1] / size, p[:, 2] / size, seed)


def folds(s, angle, p, length, slant, seed, sharp=.75, across=.055):
    """Soft rolls of cloth across a sleeve or a leg, with narrow valleys
    between them. From -.6 to .4."""
    warp = .9 * rough(p, .07, seed) + .35 * rough(p, .03, seed + 1)
    phase = (s + slant * across * np.cos(angle - seed)) / length + warp
    return np.abs(np.sin(np.pi * phase)) ** sharp - .6


def bell(x, width):
    return np.exp(-(x / width) ** 2)


def solid_of(g):
    from shell import Solid
    v, f = g.mesh()
    return Solid(v, f)


# --- pieces -------------------------------------------------------------------

def torso(kind, rows, figure, seed, shoulders=.062):
    """The upper part of a body in its clothes, without the sleeves."""
    top = figure.shoulder
    lo = [-.36, rows[0][0] - .03, -.30]
    hi = [.36, figure.neck[1] + .05, .34]
    g = Field(lo, hi, CELL)
    g.d[:] = np.minimum(g.d, lofted(rows)(*g.grid()).astype(F32))
    s = shoulders
    for x in (1, -1):
        g.add(capsule([0, figure.neck[1] - .045, -.022], top * [x * .66, 1, 1]
                      + [0, -.010 * s / .058, 0], s * 1.02, s * .98), .05, .03)
    g.add(capsule([0, figure.neck[1] - .06, -.016], [0, figure.neck[1] + .012, -.012],
                  .058, .056), .025, .03)
    g.soften(4)
    hem, height = rows[0][0], figure.neck[1] - rows[0][0]

    def worn(p):
        x, y, z = p.T
        angle = np.arctan2(x, z)
        up = (y - hem) / height
        out = np.zeros(len(p))
        if kind == 'puffer':
            band = .066
            row = np.abs(np.sin(np.pi * (y - hem) / band))
            out += .013 * (row ** .45 - .7) * smoothstep(1.0, .86, up)
            wrinkle = rough(p * [1, .5, 1], .016, seed) - .5
            out += .0045 * wrinkle * (1 - row ** 2)
        else:
            # Cloth hangs from the chest and lies in folds above the belt.
            hang = folds(angle * .16, 0 * angle, p * [1, .30, 1], .062, 0, seed)
            belt = folds(y, angle, p, .052, .9, seed + 3)
            pull = folds(y + np.abs(x) * .9, angle, p, .060, .3, seed + 5)
            soft = 1.35 if kind == 'knit' else 1.0
            out += soft * .0085 * hang * smoothstep(.80, .55, up) * smoothstep(.12, .42, up)
            out += soft * .0100 * belt * bell(up - .22, .17)
            out += .0085 * pull * bell(up - .70, .13) * smoothstep(.06, .13, np.abs(x))
        front = z > 0
        if kind in ('jacket', 'puffer'):
            flap = front * bell(x - .012, .010)
            out += .0040 * flap * (up < .93)
        if kind == 'jacket':
            # It stands open at the top, with a collar that is turned down.
            v = np.abs(x) - .052 * smoothstep(.66, .97, up)
            out -= .010 * front * smoothstep(.004, -.004, v) * (up > .66)
            lapel = np.abs(x) - .060 - .040 * smoothstep(.74, .97, up)
            out += .0055 * front * smoothstep(.003, -.003, lapel) * smoothstep(-.002, .004, v) \
                * smoothstep(.72, .78, up)
            pocket = np.maximum(np.abs(np.abs(x) - .105) - .038, np.abs(up - .19) - .010)
            out += .0045 * front * smoothstep(.003, -.003, pocket)
        if kind == 'cardigan':
            v = np.abs(x) - .008 - .050 * smoothstep(.55, .98, up)
            out -= .0070 * front * smoothstep(.003, -.003, v)
            out += .0035 * front * bell(v - .012, .010)
        if kind == 'hoodie':
            pocket = np.maximum(np.abs(x) - .105 - .05 * (up - .2), np.abs(up - .19) - .10)
            out += .0050 * front * smoothstep(.004, -.004, pocket)
            # The hood lies on the shoulders.
            hood = bell(y - figure.neck[1] + .012 + .035 * front * (np.abs(x) < .1), .030)
            out += .030 * hood * smoothstep(-1.2, .3, -np.cos(angle) + .3)
            for s_ in (1, -1):
                cord = np.abs(x - s_ * (.026 + .06 * (up - .78)))
                out += .0045 * front * bell(cord, .0045) * (up > .74) * (up < .95)
        if kind in ('knit', 'hoodie'):
            out -= .0050 * bell(up - .075, .012)
        if kind != 'puffer':
            out += .0030 * bell(y - hem - .004, .006)
        return out

    near_surface(g, worn)
    g.soften(1)
    # It ends in a clean hem.
    g.clip(lambda x, y, z: hem + .002 - y)

    def paint(p, n):
        x, y, z = p.T
        up = (y - hem) / height
        front = n[:, 2] > 0
        light = .97 + .16 * (rough(p, .08, seed) - .5) + .08 * (rough(p, .012, seed + 1) - .5)
        colour = np.repeat(light[:, None], 3, 1)
        paint_ = np.ones(len(p))
        if kind in ('jacket', 'puffer'):
            zip_ = front * smoothstep(.0045, .0025, np.abs(x)) * (up < (.68 if kind == 'jacket'
                                                                        else .98))
            colour = colour * (1 - zip_[:, None]) + zip_[:, None] * .23
            paint_ = paint_ * (1 - zip_)
            seam = bell(np.abs(x) - .017, .0016) * front * (up < .66)
            colour *= 1 - .3 * seam[:, None]
        if kind == 'jacket':
            v = front * smoothstep(.003, -.001, np.abs(x) - .050 * smoothstep(.66, .97, up)) \
                * (up > .66)
            shirt = np.array([.80, .79, .76]) * (1 - .10 * (np.abs((y * 90) % 1 - .5) < .1)[:, None])
            colour = colour * (1 - v[:, None]) + v[:, None] * shirt
            paint_ *= 1 - v
        if kind == 'cardigan':
            v = front * smoothstep(.002, -.002, np.abs(x) - .006
                                   - .050 * smoothstep(.55, .98, up))
            colour = colour * (1 - v[:, None]) + v[:, None] * np.array([.78, .73, .66])
            paint_ *= 1 - v
            for k in range(5):
                b = front * smoothstep(.0065, .0045, np.hypot(x + .016, y - hem - .05 - k * .070))
                colour = colour * (1 - b[:, None]) + b[:, None] * .62
                paint_ *= 1 - b
        if kind == 'hoodie':
            for s_ in (1, -1):
                b = front * smoothstep(.0050, .0030, np.abs(x - s_ * (.026 + .06 * (up - .78)))) \
                    * (up > .74) * (up < .95)
                colour = colour * (1 - b[:, None]) + b[:, None] * .82
                paint_ *= 1 - b
        if kind in ('knit', 'hoodie', 'cardigan'):
            ribs = smoothstep(.085, .070, up)
            colour *= (1 - ribs * .16 * (np.sin(np.arctan2(x, z) * 95) > 0))[:, None]
        return np.c_[colour, paint_]

    return solid_of(g), paint


def sleeve(kind, figure, seed, thick=(.062, .052, .034), tail=.004):
    """The left sleeve, from the shoulder to the wrist."""
    s, e, w = (figure.at(b) for b in ('ARM_L', 'FOREARM_L', 'HAND_L'))
    w = w + K.unit(w - e) * tail
    p = np.stack([s, e, w])
    g = Field(p.min(0) - .10, p.max(0) + .10, CELL)
    g.add(capsule(s, e, thick[0], thick[1]), 0, .05)
    g.add(capsule(e, w, thick[1], thick[2]), .04, .05)
    g.soften(3)
    bones = Bones([s, e, w], [0, .4, 1])
    elbow, end = bones.s[1], bones.s[2]

    def worn(q):
        a, off, angle = bones(q)
        out = np.zeros(len(q))
        if kind == 'puffer':
            row = np.abs(np.sin(np.pi * a / .060))
            out += .011 * (row ** .45 - .7) * smoothstep(end, end - .03, a)
            out += .0040 * (rough(q, .016, seed) - .5)
        else:
            f = folds(a, angle, q, .043, .8, seed, across=thick[1])
            inner = .55 + .45 * np.cos(angle)
            out += .0125 * f * bell(a - elbow, .060) * (.45 + .55 * inner)
            out += .0090 * f * bell(a - end + .045, .040)
            out += .0060 * folds(a, angle, q, .080, 2.2, seed + 2, across=thick[1])
        out += .0040 * bell(a - end + .012, .010)
        return out

    near_surface(g, worn)
    d = K.unit(w - e)
    g.clip(lambda x, y, z: (x - w[0]) * d[0] + (y - w[1]) * d[1] + (z - w[2]) * d[2])

    def paint(q, n):
        a, off, angle = bones(q)
        light = .97 + .16 * (rough(q, .08, seed) - .5) + .08 * (rough(q, .012, seed + 1) - .5)
        if kind in ('knit', 'hoodie', 'cardigan'):
            light = light * (1 - .22 * bell(a - end + .040, .003))
            light = light * (1 - .12 * (a > end - .038) * (np.sin(angle * 26) > 0))
        else:
            light = light * (1 - .25 * bell(a - end + .022, .0016))
        return np.c_[np.repeat(light[:, None], 3, 1), np.ones(len(q))]

    return solid_of(g), paint


def hand(figure, size=1.0):
    """The left hand with its fingers a little curled, from the players."""
    import anatomy as A
    g = A.arm(.0016)
    v, f = g.mesh()
    m = v[:, 1] < A.WRIST + .055
    keep = m[f].all(1)
    f = f[keep]
    used = np.unique(f)
    back = np.zeros(len(v), int)
    back[used] = np.arange(len(used))
    v = (v[used] - [0, A.WRIST, 0]) * size * 1.06
    r, at, _ = figure.bind['HAND_L']
    # The players' palm looks to the body, as ours does.
    v = v @ r.T + at

    def paint(q, n):
        p = (q - at) @ r
        light = .98 + .10 * (rough(q, .02, 3) - .5)
        tips = smoothstep(-.10, -.17, p[:, 1] / size)
        colour = np.stack([light * (1 + .03 * tips), light * (1 - .10 * tips),
                           light * (1 - .12 * tips)], 1)
        return np.c_[colour, np.ones(len(q))]

    from shell import Solid
    return Solid(v, back[f]), paint


def leg(kind, figure, seed, thick=(.088, .064, .054)):
    """The left leg of a pair of trousers."""
    h, k, a = (figure.at(b) for b in ('THIGH_L', 'SHIN_L', 'FOOT_L'))
    up = h + K.unit(h - k) * .05
    end = a + [0, .012, 0]
    p = np.stack([up, k, end])
    g = Field(p.min(0) - .12, p.max(0) + .12, CELL)
    g.add(capsule(up + [.004, 0, -.004], k, thick[0], thick[1]), 0, .05)
    g.add(capsule(k, end + [0, -.02, 0], thick[1] * .98, thick[2]), .04, .05)
    g.add(ellipsoid(k + [0, .018, .022], [.040, .040, .034]), .03, .03)
    g.add(ellipsoid(k * .62 + end * .38 + [0, .06, -.022], [.044, .100, .044]), .03, .03)
    g.soften(3)
    bones = Bones([h, k, end], [0, .3, 1])
    knee, last = bones.s[1], bones.s[2]
    stiff = kind == 'jeans'

    def worn(q):
        s, off, angle = bones(q)
        f = folds(s, angle, q, .050 if stiff else .070, .9, seed, across=.06)
        behind = .5 - .5 * np.cos(angle)
        out = .0150 * f * bell(s - knee, .070) * (.25 + .75 * behind)
        out += .0135 * f * bell(s - last + .04, .060)
        out += .0100 * folds(s, angle, q, .055, 1.8, seed + 3, across=.08) * bell(s, .10)
        out += .0065 * folds(s, angle, q, .12, 2.4, seed + 5, across=.06)
        if not stiff:
            out += .0040 * bell(np.abs(angle) , .10) * smoothstep(0, .1, s)
        out += .0035 * bell(np.abs(np.abs(angle) - 1.57), .05) * stiff
        out += .0030 * bell(s - last + .008, .008)
        return out

    near_surface(g, worn)
    g.clip(lambda x, y, z: end[1] - y)

    def paint(q, n):
        s, off, angle = bones(q)
        light = .95 + .18 * (rough(q, .07, seed) - .5) + .10 * (rough(q, .010, seed + 1) - .5)
        if stiff:
            worn_ = bell(angle, .75) * (bell(s - knee, .11) + .75 * bell(s - knee * .45, .13))
            light = light * (1 + .42 * np.clip(worn_, 0, 1.2))
            light = light * (1 - .28 * bell(np.abs(np.abs(angle) - 1.57), .035))
            light = light * (1 - .22 * bell(s - last + .020, .003))
        return np.c_[np.repeat(light[:, None], 3, 1), np.ones(len(q))]

    return solid_of(g), paint


def shoe(kind, figure, size=1.0):
    """The left shoe, standing level, with the ankle in it."""
    a = figure.at('FOOT_L')
    k = size
    g = Field(a + np.array([-.075, -.10, -.11]) * k, a + np.array([.08, .14, .23]) * k, .0024)

    def at(x, y, z):
        return a + np.array([x, y, z]) * k

    boot = kind == 'boot'
    low = -.052
    g.add(capsule(at(0, low, -.045), at(.004, low, .060), .036 * k, .042 * k), 0, .03)
    g.add(ellipsoid(at(.004, low + .002, .105), np.array([.046, .034, .070]) * k), .03, .03)
    g.add(ellipsoid(at(0, low + .035, .030), np.array([.034, .044, .075]) * k), .04, .03)
    g.add(capsule(at(0, -.03, -.022), at(0, .10 if boot else .015, -.014), .043 * k,
                  (.050 if boot else .041) * k), .03, .03)
    if not boot:
        g.add(capsule(at(0, 0, -.012), at(0, .11, -.010), .031 * k, .034 * k), .004, .03)
    g.soften(2)
    # The sole.
    g.push(lambda x, y, z: .0045 * k * smoothstep(-.064 * k, -.068 * k, y - a[1])
           * np.ones(np.broadcast_shapes(x.shape, y.shape, z.shape)), 0)
    if not boot:
        def laces(q):
            p = (q - a) / k
            on = (np.abs(p[:, 0] - .002) < .020) * smoothstep(.035, .045, p[:, 2]) \
                * smoothstep(.098, .088, p[:, 2]) * (p[:, 1] > low + .02)
            return .0035 * k * on * (np.sin(p[:, 2] * 2 * np.pi / .0135) > .1)
        near_surface(g, laces, .01)
    g.clip(lambda x, y, z: (a[1] - .085 * k) - y)

    def paint(q, n):
        p = (q - a) / k
        light = .95 + .15 * (rough(q, .03, 9) - .5)
        colour = np.repeat(light[:, None], 3, 1)
        own = np.zeros(len(q))
        sole = smoothstep(-.061, -.064, p[:, 1])
        tone = np.array([.20, .19, .18]) if boot else np.array([.80, .79, .76])
        colour = colour * (1 - sole[:, None]) + sole[:, None] * tone
        own = np.maximum(own, sole)
        if not boot:
            on = (np.abs(p[:, 0] - .002) < .020) * (p[:, 2] > .040) * (p[:, 2] < .095) \
                * (p[:, 1] > low + .02) * (np.sin(p[:, 2] * 2 * np.pi / .0135) > .1)
            sock = smoothstep(.020, .024, p[:, 1])
            colour = colour * (1 - on[:, None]) + on[:, None] * .80
            colour = colour * (1 - sock[:, None]) + sock[:, None] * np.array([.34, .34, .36])
            own = np.maximum(own, np.maximum(on, sock))
        return np.c_[colour, 1 - own]

    return solid_of(g), paint


def skirt(figure, seed):
    """A long skirt that both legs lift: from the waist to below the knees."""
    h, k, a = (figure.at(b) for b in ('THIGH_L', 'SHIN_L', 'FOOT_L'))
    end = k * .42 + a * .58
    g = Field([-.34, end[1] - .04, -.22], [.34, h[1] + .14, k[2] + .22], CELL + .0005)
    x_ = np.array([-1, 1, 1])
    g.add(ellipsoid([0, h[1] + .03, -.012], [.165, .13, .125]), 0, .05)
    for s in (1, -1):
        m = x_ if s < 0 else 1
        g.add(capsule(h * m, k * m, .098, .086), .10, .06)
        g.add(capsule(k * m, end * m, .088, .110), .10, .06)
    g.add(capsule([0, k[1], k[2] - .005], [0, end[1], end[2] - .01], .085, .105), .08, .06)
    g.add(capsule([0, h[1] - .03, .02], [0, k[1], k[2] - .01], .10, .085), .08, .06)
    g.soften(4)

    def worn(q):
        x, y, z = q.T
        down = smoothstep(k[1] + .06, end[1], y)
        around = np.arctan2(x, z - k[2] + .02)
        hang = np.abs(np.sin(around * 5.5 + 1.6 * rough(q * [1, .3, 1], .12, seed))) ** .8 - .6
        lap = folds(z * .8 - y * .4, x * 6, q, .085, .5, seed + 2)
        return .020 * hang * down + .0075 * lap * (1 - down)

    near_surface(g, worn, .03)
    g.clip(lambda x, y, z: end[1] - y)

    def paint(q, n):
        light = .96 + .16 * (rough(q, .08, seed) - .5) + .06 * (rough(q, .012, seed) - .5)
        # A border along the hem.
        light = light * (1 - .28 * bell(q[:, 1] - end[1] - .028, .004))
        return np.c_[np.repeat(light[:, None], 3, 1), np.ones(len(q))]

    return solid_of(g), paint, end


def scarf(figure, seed=4):
    """A knitted scarf, once around the neck, both ends on the chest."""
    n = figure.neck
    g = Field(n + [-.17, -.36, -.14], n + [.17, .06, .20], .0026)
    for i in range(14):
        a, b = i / 14 * 2 * np.pi, (i + 1) / 14 * 2 * np.pi

        def on(t):
            return n + [.083 * np.sin(t), -.034 - .024 * np.cos(t), .080 * np.cos(t) + .004]
        g.add(capsule(on(a), on(b), .030, .030), .012, .02)
    for x, low in ((.034, -.300), (-.030, -.255)):
        g.add(capsule(n + [x * .7, -.060, .098], n + [x, -.15, .118], .034, .034), .015, .02)
        g.add(capsule(n + [x, -.15, .118], n + [x * 1.15, low, .122], .034, .036), .01, .02)
    g.clip(lambda x, y, z: n[1] - .318 - y)

    def worn(q):
        x, y, z = (q - n).T
        around = np.arctan2(x, z)
        ring = y > -.085
        return .0060 * np.where(ring, folds(y * 1.2 + around * .02, around, q, .030, .3, seed),
                                folds(x, 0 * x, q * [1, .3, 1], .024, 0, seed))

    near_surface(g, worn, .015)

    def paint(q, n_):
        x, y, z = (q - n).T
        light = .97 + .14 * (rough(q, .02, seed) - .5)
        along = np.where(y > -.085, np.arctan2(x, z) * .085, y)
        light = light * (1 - .10 * (np.sin(along * 2 * np.pi / .010) > .3))
        # Stripes: the other half of them is light.
        stripe = smoothstep(-.12, .12, np.sin(along * 2 * np.pi / .105 + .9))
        colour = np.repeat(light[:, None], 3, 1)
        colour = colour * (1 - stripe[:, None]) + stripe[:, None] * np.array([.86, .84, .79]) \
            * light[:, None]
        return np.c_[colour, 1 - stripe]

    return solid_of(g), paint
