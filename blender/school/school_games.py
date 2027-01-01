# SPDX-License-Identifier: GPL-2.0-or-later
"""What lies flat around the schoolyard: the yard, the sand, lawns, streets and
the sports ground, and the games that are painted on it. Imported by
school_gathered.py."""
import math

import numpy as np

import ashore
import school_house as house
import school_plan as p

CHALK = (1.0, 0.98, 0.92)
## The paints of the games: trodden for years, none of them loud.
RED, YELLOW, BLUE, GREEN = (0.86, 0.36, 0.27), (1.0, 0.78, 0.25), (0.3, 0.56, 0.78), (0.38, 0.65, 0.36)
## The yard is paved with concrete in large bays.
YARD = (0.78, 0.78, 0.77)


class Chalk:
    """Draws on the ground: flat shapes that take their light from the chart
    the ground itself has. Points are x and v of a game's own axes, v pointing
    away from the camera."""

    def __init__(self, kit, chart, origin, lift=0.008):
        self.kit, self.chart, self.origin, self.lift = kit, chart, origin, lift
        self.place(0.0, 0.0)

    def place(self, x, z, turn=0.0, scale=1.0):
        self.x, self.z, self.scale = x, z, scale
        self.cos, self.sin = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        return self

    def shape(self, points, paint=CHALK, lift=0.0):
        """A flat outline, counter-clockwise seen from above."""
        ring, uv, light = [], [], []
        for u, v in points:
            u, v = u * self.scale, v * self.scale
            x, z = self.x + u * self.cos - v * self.sin, self.z - u * self.sin - v * self.cos
            ring.append((x, p.GROUND + self.lift + lift, z))
            uv.append((x, -z))
            light.append((x - self.origin[0], self.origin[1] - z))
        self.kit.use("cast", paint)
        self.kit.density = 1.0
        self.kit.add(ring, [list(range(len(ring)))], uv, light, [self.chart - len(self.kit.charts)], [])

    def line(self, a, c, wide=0.06, paint=CHALK, lift=0.004):
        a, c = np.array(a, dtype=float), np.array(c, dtype=float)
        d = (c - a) / max(float(np.linalg.norm(c - a)), 1e-6)
        n = np.array((-d[1], d[0])) * wide / 2
        self.shape([a - n, c - n, c + n, a + n], paint, lift)

    def box(self, x0, v0, x1, v1, paint=CHALK, lift=0.0):
        self.shape([(x0, v0), (x1, v0), (x1, v1), (x0, v1)], paint, lift)

    def frame(self, x0, v0, x1, v1, wide=0.06):
        h = wide / 2
        for a, c in (((x0 - h, v0), (x1 + h, v0)), ((x0 - h, v1), (x1 + h, v1)), ((x0, v0), (x0, v1)),
                     ((x1, v0), (x1, v1))):
            self.line(a, c, wide)

    def ring(self, x, v, r, inner=0.0, paint=CHALK, sides=28, start=0.0, end=2 * math.pi, lift=0.0):
        """A disc, a ring, or a part of one."""
        steps = np.linspace(start, end, max(2, round(sides * (end - start) / (2 * math.pi))) + 1)
        for a, c in zip(steps, steps[1:]):
            at = lambda t, q: (x + math.cos(t) * q, v + math.sin(t) * q)
            self.shape([at(a, inner), at(a, r), at(c, r), at(c, inner)] if inner > 0.0 else
                       [(x, v), at(a, r), at(c, r)], paint, lift)

    def figure(self, sign, x, v, size, wide=0.05, paint=CHALK):
        """A number, its lower left corner at x, v."""
        for a, c in house.FIGURES[sign]:
            self.line((x + a[0] * size, v + a[1] * size), (x + c[0] * size, v + c[1] * size), wide, paint, 0.006)


def hopscotch(c):
    """Eight boxes and a heaven."""
    tones = [YELLOW, BLUE, GREEN, RED]
    s = 0.62
    boxes = [(0, 0), (0, 1), (-0.5, 2), (0.5, 2), (0, 3), (-0.5, 4), (0.5, 4), (0, 5)]
    for i, (x, v) in enumerate(boxes):
        x0, v0 = (x - 0.5) * s, v * s
        if i % 2 == 0:
            c.box(x0, v0, x0 + s, v0 + s, tones[i // 2 % 4])
        c.frame(x0, v0, x0 + s, v0 + s)
        c.figure(str(i + 1), x0 + s * 0.32, v0 + s * 0.22, s * 0.56)
    c.ring(0.0, 6 * s, s * 0.95, 0.0, YELLOW, 20, 0.0, math.pi)
    c.ring(0.0, 6 * s, s * 0.99, s * 0.89, CHALK, 20, 0.0, math.pi, lift=0.004)


def snail(c, turns=2.6, r=1.75):
    """One hops from box to box into its middle."""
    tones = [BLUE, YELLOW, GREEN, RED]
    count = 20
    steps = np.linspace(0.0, turns * 2 * math.pi, count * 3 + 1)
    wide = r / (turns + 0.35)
    far = lambda t: r - wide * t / (2 * math.pi)
    at = lambda t, q: (math.cos(t) * q, math.sin(t) * q)
    for i in range(count):
        part = steps[i * 3:i * 3 + 4]
        for a, d in zip(part, part[1:]):
            if i % 2 == 0:
                c.shape([at(a, max(far(a) - wide, 0.02)), at(a, far(a)), at(d, far(d)),
                         at(d, max(far(d) - wide, 0.02))],
                        tones[i // 2 % 4])
            c.line(at(a, far(a)), at(d, far(d)), 0.05)
        t = part[0]
        c.line(at(t, max(far(t) - wide, 0.0)), at(t, far(t)), 0.05)
    # Its head looks out of the last box.
    c.ring(r + 0.16, -0.24, 0.32, 0.0, YELLOW, 16)
    c.ring(r + 0.16, -0.24, 0.34, 0.28, CHALK, 16, lift=0.004)
    for s in (0.0, 0.2):
        c.line((r + 0.2 + s * 0.6, -0.5), (r + 0.26 + s, -0.86), 0.05)
    c.ring(r + 0.26, -0.24, 0.05, 0.0, CHALK, 8, lift=0.006)


def maze(c, r=2.0):
    """Rings with gaps, and walls between some of them."""
    rng = np.random.default_rng(8)
    c.ring(0.0, 0.0, r + 0.12, 0.0, (0.34, 0.56, 0.72), 40)
    rings = 5
    step = r / rings
    gap_at = 0.3
    for i in range(rings, 0, -1):
        q = i * step
        gap = 0.62 / q
        c.ring(0.0, 0.0, q + 0.03, q - 0.03, CHALK, 40, gap_at + gap / 2, gap_at + 2 * math.pi - gap / 2, 0.004)
        if i > 1:
            # A wall beside the gap makes one go the long way round.
            t = gap_at + gap / 2 + 0.12
            c.line((math.cos(t) * (q - step), math.sin(t) * (q - step)), (math.cos(t) * q, math.sin(t) * q), 0.06)
        gap_at += 2.4 + float(rng.uniform(0.0, 1.4))
    c.ring(0.0, 0.0, 0.2, 0.0, RED, 12, lift=0.006)


def four_square(c, s=1.25):
    """Four boxes for a ball and four players."""
    for (x, v), paint in zip(((0, 0), (1, 0), (1, 1), (0, 1)), (GREEN, YELLOW, BLUE, RED)):
        c.box((x - 1) * s, (v - 1) * s, x * s, v * s, paint)
        c.figure("1234"[(x + 2 * v) % 4], (x - 0.62) * s, (v - 0.72) * s, 0.55)
    c.frame(-s, -s, s, s, 0.07)
    c.line((-s, 0.0), (s, 0.0), 0.07)
    c.line((0.0, -s), (0.0, s), 0.07)


def lanes(c, long=13.0, count=4):
    """Running lanes with their numbers, along x."""
    for i in range(count + 1):
        c.line((0.0, i * 0.95), (long, i * 0.95), 0.06)
    for i in range(count):
        c.figure(str(i + 1), 0.35, i * 0.95 + 0.2, 0.55, 0.07)
    c.line((1.15, 0.0), (1.15, count * 0.95), 0.07)
    c.line((long - 0.4, 0.0), (long - 0.4, count * 0.95), 0.07)


def half_court(c):
    """Half a court for basketball before the wall with the hoop; the wall is
    at v 0."""
    c.box(-1.8, 0.0, 1.8, 4.6, RED)
    c.frame(-1.8, 0.02, 1.8, 4.6)
    c.ring(0.0, 4.6, 1.8, 1.73, CHALK, 32, 0.0, math.pi, 0.004)
    c.ring(0.0, 1.1, 5.2, 5.13, CHALK, 44, 0.35, math.pi - 0.35, 0.004)


def drawings(c):
    """What the small ones drew with chalk by the way to the entrance: a sun,
    a house, a snake, flowers, a fish."""
    def chain(points, paint, wide=0.05):
        for a, d in zip(points, points[1:]):
            c.line(a, d, wide, paint)

    c.place(5.6, -19.2, 12)
    c.ring(0.0, 0.0, 0.3, 0.24, YELLOW, 14)
    for i in range(9):
        a = i * 2 * math.pi / 9
        c.line((math.cos(a) * 0.4, math.sin(a) * 0.4), (math.cos(a) * 0.62, math.sin(a) * 0.62), 0.05, YELLOW)
    c.place(8.6, -19.5, -6)
    chain([(0, 0), (1.1, 0), (1.1, 0.8), (0.55, 1.35), (0, 0.8), (0, 0)], RED)
    chain([(0, 0.8), (1.1, 0.8)], RED)
    chain([(0.4, 0), (0.4, 0.45), (0.7, 0.45), (0.7, 0)], CHALK)
    for i in range(3):
        c.line((1.5 + i * 0.35, 0.0), (1.5 + i * 0.35, 0.4), 0.04, GREEN)
        c.ring(1.5 + i * 0.35, 0.5, 0.12, 0.0, (BLUE, YELLOW, RED)[i], 8)
    c.place(-3.9, -14.7, 4)
    chain([(i * 0.16, 0.22 * math.sin(i * 0.9)) for i in range(17)], GREEN, 0.09)
    c.ring(2.68, 0.2, 0.15, 0.0, GREEN, 10)
    c.place(-9.4, -19.0, -14)
    chain([(0.0, 0.0), (0.4, 0.28), (0.9, 0.25), (1.2, 0.0), (0.9, -0.25), (0.4, -0.28), (0.0, 0.0), (-0.35, 0.25),
           (-0.35, -0.25), (0.0, 0.0)], BLUE)
    c.ring(0.92, 0.06, 0.05, 0.0, CHALK, 7)


def ground(kit):
    """The yard, the streets along two of its sides, and the land behind."""
    x0, x1, z0, z1 = p.LIT
    # The first chart: tufts of grass look their light up there.
    here = ashore._chart(kit, x1 - x0, z1 - z0, 11.5)
    origin = (x0, z1)

    def lay(a, c, d, e, layer, **more):
        if c - a > 0.01 and e - d > 0.01:
            ashore._piece(kit, here, origin, (a, c, d, e), layer, **{"waves": 0.004, **more})

    grass = dict(cell=1.3, high=lambda x, z: 0.035)
    bays = dict(paint=YARD)
    X, Z = p.CAGE_X - 0.3, p.CAGE_Z - 0.3
    sx0, sx1, sz0, sz1 = p.SAND
    gx0, gx1, gz0, gz1 = p.GARDEN
    way = (p.STAIRS[0] - 0.7, p.STAIRS[1] + 0.7)
    near = -Z
    # Left of the way to the entrance: the yard around the sand.
    lay(x0, sx0, sz0, near, "cast", **bays)
    lay(sx0, sx1, sz0, sz1, "gravel", paint=(1.0, 0.88, 0.7))
    lay(sx0, sx1, sz1, near, "cast", **bays)
    lay(sx1, way[0], sz0, near, "cast", **bays)
    lay(x0, way[0], p.WALKWAY[3], sz0, "cast", **bays)
    lay(x0, p.WALKWAY[1], p.WALKWAY[2], p.WALKWAY[3], "flags")
    lay(x0, p.WALKWAY[1], p.FRONT, p.WALKWAY[2], "lawn", **grass)
    lay(p.WALKWAY[1], way[0], p.FRONT + 1.3, p.WALKWAY[3], "flags")
    lay(p.WALKWAY[1], way[0], p.FRONT, p.FRONT + 1.3, "earth")
    lay(way[0], way[1], p.FRONT, near, "flags")
    # Right of it, as far as the garden.
    lay(way[1], gx0, -24.6, near, "cast", **bays)
    lay(way[1], gx0, p.GABLE_FRONT - 1.0 + 1.3, -24.6, "flags")
    lay(way[1], p.GABLE[0], p.FRONT, p.GABLE_FRONT + 0.3, "earth")
    lay(p.GABLE[1], gx0, p.FRONT, p.GABLE_FRONT + 0.3, "earth")
    lay(gx0, gx1, gz0, gz1, "earth", paint=(1.0, 0.92, 0.82))
    lay(gx0, gx1, gz1, near, "flags")
    lay(gx0, gx1, p.FRONT, gz0, "lawn", **grass)
    lay(gx1, x1, p.FRONT, near, "flags")
    # Behind, between the gym and the school and past the garden.
    lay(x0, p.WING[0], z0, p.FRONT, "lawn", **grass)
    lay(p.GABLE[1], x1, z0, p.FRONT, "lawn", **grass)
    # The ends of the cage and the near side.
    ex0, ex1, ez0, ez1 = p.END_LAWN
    lay(x0, -X, -Z, Z, "cast", **bays)
    lay(X, ex0, -Z, Z, "flags")
    lay(ex0, ex1, ez0, ez1, "lawn", **grass)
    lay(ex0, ex1, -Z, ez0, "flags")
    lay(ex0, ex1, ez1, Z, "flags")
    lay(ex1, x1, -Z, Z, "flags")
    nx0, nx1, nz0, nz1 = p.NEAR_LAWN
    lay(x0, x1, Z, nz0, "cast", **bays)
    lay(-nx0, nx0, nz0, p.NEAR, "flags")
    for s in (-1, 1):
        def span(u, v):
            return sorted((s * u, s * v))
        lay(*span(nx0, nx1), nz0, p.NEAR, "lawn", **grass)
        lay(*span(nx1, p.EAST if s > 0 else -x0), nz0, p.NEAR, "cast", **bays)
    # The games.
    c = Chalk(kit, here, origin)
    hopscotch(c.place(-11.4, -15.2, 14))
    snail(c.place(-5.0, -17.6, 20))
    maze(c.place(13.0, -18.6))
    four_square(c.place(18.4, -16.9, 10))
    drawings(c)
    lanes(c.place(-14.6, -20.4, 0))
    half_court(c.place(-31.0, p.GYM[2] + 2.5 * (p.GYM[3] - p.GYM[2]) / 6, -90))
    hopscotch(c.place(-26.6, 6.4, 180))
    snail(c.place(-27.0, 10.6, 120), 2.2, 1.4)
    # The streets: at the right end, and past the near side.
    a, e = p.EAST, p.SIDE_FRONT + 0.4
    side = ashore._chart(kit, e - a, 90.0, 6.0)
    for u, v, layer, y in ((a, a + 2.1, "setts", p.ROAD), (a + 2.1, a + p.STREET - 2.1, "asphalt", p.ROAD + 0.03),
                           (a + p.STREET - 2.1, a + p.STREET, "setts", p.ROAD), (a + p.STREET, e, "flags", p.KERB)):
        ashore._piece(kit, side, (a, 30.0), (u, v, -60.0, 30.0), layer, cell=2.2, y=y)
    on = ashore._chart(kit, e - a, 60.0, 2.0)
    ashore._piece(kit, on, (a, -60.0), (a, e, -120.0, -60.0), "asphalt", cell=6.0, y=p.ROAD)
    back = ashore._chart(kit, 2 * p.OUTER, p.NEAR_FRONT - p.NEAR, 5.0)
    edge = p.NEAR + p.STREET
    for d, e, layer, y in ((p.NEAR, p.NEAR + 2.1, "setts", p.ROAD - 0.01),
                           (p.NEAR + 2.1, edge - 2.1, "asphalt", p.ROAD + 0.02),
                           (edge - 2.1, edge, "setts", p.ROAD - 0.01), (edge, p.NEAR_FRONT, "flags", p.KERB + 0.004)):
        ashore._piece(kit, back, (-p.OUTER, p.NEAR_FRONT), (-p.OUTER, p.OUTER, d, e), layer, cell=3.0, y=y)
    # The sports ground: a lawn with a track of ash around it.
    fx0, fx1, fz0, fz1 = p.FIELD
    field = ashore._chart(kit, fx1 - fx0, fz1 - fz0 + 2.0, 4.0)
    at = (fx0, fz1)
    ash = (0.86, 0.5, 0.4)
    ashore._piece(kit, field, at, (fx0 + 4, fx1 - 4, fz0 + 3.6, fz1 - 3.6), "lawn", cell=4.0, y=0.01)
    for box in ((fx0, fx1, fz1 - 3.6, fz1), (fx0, fx1, fz0, fz0 + 3.6), (fx0, fx0 + 4, fz0 + 3.6, fz1 - 3.6),
                (fx1 - 4, fx1, fz0 + 3.6, fz1 - 3.6)):
        ashore._piece(kit, field, at, box, "cast", cell=4.0, y=0.012, paint=ash)
    for k in range(1, 4):
        ashore._piece(kit, field, at, (fx0, fx1, fz1 - k * 0.95, fz1 - k * 0.95 + 0.07), "cast", cell=8.0, y=0.03)
    # Gardens, lawns and what the town stands on.
    for box, layer, paint, y in (
            ((-420, 420, -420, -62.0), "lawn", (0.95, 0.95, 0.9), -0.14),
            ((-420, p.LIT[0], -62.0, p.NEAR), "lawn", (0.95, 0.95, 0.9), -0.05),
            ((p.LIT[0], p.EAST, -62.0, p.LIT[2]), "lawn", (0.95, 0.95, 0.9), -0.05),
            ((p.SIDE_FRONT + 0.4, 420, -62.0, p.NEAR), "lawn", (0.95, 0.95, 0.9), -0.05),
            ((-420, 420, p.NEAR_FRONT, 420), "lawn", (0.95, 0.95, 0.9), -0.05)):
        wide = box[1] - box[0]
        chart = ashore._chart(kit, wide, box[3] - box[2], 0.3 if wide > 200 else 2.5)
        ashore._piece(kit, chart, (box[0], box[3]), box, layer, cell=40.0 if wide > 200 else 6.0, y=y, paint=paint)


def edging(kit):
    """Kerbs of the streets, stones around lawns, sand and garden."""
    kit.density = 0.0

    def around(x0, x1, z0, z1, long=1.4, y=0.0):
        for z in (z0, z1):
            ashore._strip(kit, (x0, z), (x1, z), long=long)
        for x in (x0, x1):
            ashore._strip(kit, (x, z0), (x, z1), long=long)
    around(*p.SAND)
    around(*p.GARDEN)
    around(*p.END_LAWN, long=1.6)
    nx0, nx1, nz0, _ = p.NEAR_LAWN
    for s in (-1, 1):
        ashore._strip(kit, (s * nx0, nz0), (s * nx1, nz0), long=1.6)
        for x in (nx0, nx1):
            ashore._strip(kit, (s * x, nz0), (s * x, p.NEAR), long=1.2)
    ashore._strip(kit, (p.EAST, -60.0), (p.EAST, p.NEAR), 0.0, 0.2, 1.8)
    ashore._strip(kit, (p.EAST + p.STREET, -60.0), (p.EAST + p.STREET, p.NEAR), 0.05, 0.2, 1.8)
    ashore._strip(kit, (-p.OUTER, p.NEAR), (p.EAST, p.NEAR), 0.0, 0.2, 2.4)
    ashore._strip(kit, (-p.OUTER, p.NEAR + p.STREET), (p.OUTER, p.NEAR + p.STREET), 0.05, 0.2, 9.0)
