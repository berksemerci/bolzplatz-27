# SPDX-License-Identifier: GPL-2.0-or-later
"""The stands in the corners. A corner has an arm along each of its sides,
which goes on where the stand there ends, and the wedge between them, outside
the corner of the cage. Only the wedge is there twice, angular and round.

An arm begins at x = 0 and grows along x, as at the right end of a stand; the
arms at a left end are the same turned round. The wedge has the corner of the
cage in its origin and goes from the y axis (behind the first side) to the x
axis.

What runs along a stand is drawn along a `Run`: from `t` = 0 to 1 it leads
along the stand, for any distance from the cage.
"""

import numpy as np

import planks
import plan
import steel
import upper
from kit import (ACCENT, BARE, BOARD, CLOTH, GLASS, LAMP, PLATE, SHEET, STEEL, TIMBER, WHITE, ZINC,
                 Shape, unit)

DIAGONAL = 2 ** 0.5
LINE = (0.93, 0.79, 0.22)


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


class Arm:
    """How long an arm is, where its seats end, where its aisle is."""

    def __init__(self, name, tunnel=False):
        self.long, seats = plan.ARMS[name]
        self.name, self.tunnel = name, tunnel
        if tunnel:
            self.long -= plan.TUNNEL_WIDTH
            seats = plan.TUNNEL_SEATS
        self.seats = seats * plan.SEAT_WIDTH
        self.aisle = None if tunnel else (self.long + self.seats) / 2
        self.half = (self.long - self.seats) / 2
        self.run = straight(0.0, self.long)

    def frames(self, first, step=plan.FRAME):
        """Where frames stand. At x = 0 the stand has one already unless this
        arm is the `first` thing after its last block. The one at the end
        belongs to the wedge."""
        count = max(1, round(self.long / step))
        places = [self.long * i / count for i in range(count)]
        if self.tunnel:
            places.append(self.long - 0.06)
        return places[0 if first else 1:]


def wedge_ways(round_):
    return [around()] if round_ else legs()


def wedge_places(round_, inner):
    """Where frames of a wedge stand between its ends: how far around it, in
    degrees, and how much longer they are than others."""
    if round_:
        return [(90.0 * (i + 1) / (inner + 1), 1.0) for i in range(inner)]
    return [(45.0, DIAGONAL)]


# --- planks ----------------------------------------------------------------------------

def _piece(s, run, t0, t1, y0, y1, top, seat=False):
    """A board of some colour or none, cut to fit into a wedge."""
    draw = s.rng.random()
    if draw < (0.5 if seat else 0.2):
        paint, left = (BOARD, s.rng.uniform(0.45, 0.8)) if draw < 0.2 else \
            planks.OLD[s.rng.integers(6)]
        s.use(TIMBER, paint, left, s.rng.uniform(0.2, 0.6))
    else:
        s.use(TIMBER, BARE, 0.0, s.rng.uniform(0.15, 0.9))
    slab(s, run, t0, t1, y0, y1, top - s.rng.uniform(0.0, 0.004), planks.THICK)


def _scraps(s, run, long, cut):
    """The scraps of board on the rail behind the upper row."""
    y, at = planks.REAR + 0.01, 0.1
    while at < long - 0.7:
        size = min(s.rng.uniform(1.0, 1.4) if cut else s.rng.uniform(1.4, 3.3), long - 0.08 - at)
        paint, left = planks.OLD[s.rng.integers(6)] if s.rng.random() < 0.6 else (BARE, 0.0)
        if s.rng.random() < 0.3:
            paint, left = ACCENT, 0.7
        s.use(TIMBER, paint, left, s.rng.uniform(0.3, 0.9))
        a, b = run.at(at / long, y), run.at((at + size) / long, y)
        out = run.out((at + size / 2) / long)
        s.beam((*a, 1.46), (*b, 1.46), s.rng.uniform(0.15, 0.2), 0.024, (-out[0], -out[1], 0),
               0.004, 2)
        at += size + s.rng.uniform(0.05, 0.7)


def _bunting(s, run, t0, t1, first):
    a, b = (np.array((*run.at(t, planks.REAR - 0.03), planks.POLE - 0.05)) for t in (t0, t1))
    count = max(3, round(np.linalg.norm(b - a) / 0.314))
    line = [a + (b - a) * t - (0, 0, 0.75 * t * (1 - t)) for t in np.linspace(0, 1, count + 1)]
    s.use(CLOTH, (0.86, 0.82, 0.7), 1.0, 0.0)
    s.tube(line, 0.006, 3)
    way = unit(b - a)
    for k in range(count):
        m = (line[k] + line[k + 1]) / 2
        p, q = m + (line[k] - m) * 0.78, m + (line[k + 1] - m) * 0.78
        tip = m + np.array((way[1] * 0.01, -way[0] * 0.01, -0.27))
        s.use(CLOTH, (ACCENT, BOARD, (0.93, 0.91, 0.85))[(k + first) % 3], 1.0, 0.0)
        s.grid([[tip - way * 0.004, tip + way * 0.004], [p, q]], both=True,
               age=[[0.35, 0.35], [0.0, 0.0]])


def _rails(s, run, cuts):
    s.use(ZINC)
    for y, z in ((planks.REAR + 0.05, planks.RAIL), (planks.REAR + 0.05, 1.28),
                 (planks.REAR + 0.05, 0.24), (planks.FRONT, 0.16)):
        pipe(s, run, y, z, planks.TUBE, 6, cuts)


def planks_arm(arm, first, tunnel=False, seed=61):
    s = Shape(seed + first)
    for i, x in enumerate(arm.frames(first)):
        planks.frame(s, x, i % 2 == 1)
    ends = arm.frames(True) + ([] if tunnel else [arm.long])
    _rails(s, arm.run, 4)
    for row in plan.ROWS[0]:
        for k in range(4):
            split = [0.0, ends[s.rng.integers(1, len(ends) - 1)], arm.long]
            for a, b in zip(split, split[1:]):
                planks.board(s, a, b, plan.edge(row) + 0.10 + k * 0.205, row[1], 0.196)
        top = row[1] + plan.SEAT_HEIGHT
        middle = ends[1 + (s.rng.random() < 0.5 and arm.name == "Long")]
        for a, b in ((0.02, middle), (middle, arm.seats - 0.02)):
            planks.board(s, a, b, row[0] - 0.105, top, 0.2, True)
            planks.board(s, a, b, row[0] + 0.105, top, 0.2, True)
        for x in np.linspace(0.14, arm.seats - 0.14, 4 + (arm.seats > 6)):
            s.use(TIMBER, BARE, 0.0, s.rng.uniform(0.1, 0.7))
            s.box((x - 0.022, row[0] - 0.17, row[1]), (x + 0.022, row[0] + 0.17, top - planks.THICK),
                  0.004, grain=2, back=False)
    if not tunnel:
        planks.aisle(s.put(arm.aisle))
        s.put()
    _scraps(s, arm.run, arm.long, False)
    for i, (a, b) in enumerate(zip(ends, ends[1:])):
        _bunting(s, arm.run, a / arm.long, b / arm.long, i)
    return s


def planks_wedge(round_, seed=65):
    s = Shape(seed + round_)
    for i, (angle, wide) in enumerate([(0.0, 1.0)] + wedge_places(round_, 3) + [(90.0, 1.0)]):
        planks.frame(s.put(0, 0, 0, -angle), 0.0, i == 1, wide)
    s.put()
    for i, run in enumerate([around(6)] if round_ else legs(1)):
        for r, row in enumerate(plan.ROWS[0]):
            start, top = plan.edge(row), row[1] + plan.SEAT_HEIGHT
            pieces = plan.WEDGE[0][r] if round_ else 1
            for a in range(pieces):
                a, b = a / pieces, (a + 1) / pieces
                for k in range(4):
                    y = start + 0.10 + k * 0.205
                    _piece(s, run, a, b, y - 0.098, y + 0.098, row[1])
                for y in (row[0] - 0.105, row[0] + 0.105):
                    _piece(s, run, a, b, y - 0.1, y + 0.1, top, True)
            for t in np.linspace(0.03, 0.97, pieces + 1) if round_ else (0.12, 0.55) if i == 0 \
                    else (0.45, 0.88):
                x, y = run.at(t, row[0])
                out = run.out(t)
                s.put(x, y, 0.0, -np.degrees(np.arctan2(out[0], out[1])))
                s.use(TIMBER, BARE, 0.0, s.rng.uniform(0.1, 0.7))
                s.box((-0.022, -0.17, row[1]), (0.022, 0.17, top - planks.THICK), 0.004, grain=2,
                      back=False)
                s.put()
        _rails(s, run, 8 if round_ else 1)
        _scraps(s, run, run.long(planks.REAR), round_)
        stops = np.linspace(0, 1, 5 if round_ else 2)
        for k, (a, b) in enumerate(zip(stops, stops[1:])):
            _bunting(s, run, a, b, k + i)
    return s


# --- steel -------------------------------------------------------------------------------

def _steel_rows(s, run, aisle=None):
    edges = steel._edges()
    low = 0.0
    for i, row in enumerate(steel.ROWS):
        y0, y1, z = edges[i], edges[i + 1], row[1]
        s.use(PLATE, BARE)
        band(s, run, (y0, z), (y1 + 0.02, z), 0, rise=2)
        s.use(STEEL, BOARD)
        band(s, run, (y0, z - 0.06), (y0, z))
        if i:
            s.use(SHEET, BOARD)
            band(s, run, (y0 + 0.02, low), (y0 + 0.02, z - 0.06), 1)
            band(s, run, (y0 + 0.024, low), (y0 + 0.024, z - 0.06), 1, True)
        s.use(ZINC)
        band(s, run, (y0, z - 0.012), (y1, z - 0.012), 0, True)
        if aisle:
            s.use(STEEL, LINE)
            s.box((aisle - 0.59, y0 - 0.003, z - 0.045), (aisle + 0.59, y0 + 0.045, z + 0.004), 0.003,
                  back=False)
        low = z


def _steel_front(s, run, t0=0.0, t1=1.0):
    z0, z1, y = 0.05, steel.ROWS[0][1] - 0.055, steel.FRONT
    s.use(STEEL, ACCENT)
    band(s, run, (y - 0.012, z0), (y - 0.012, z1), t0=t0, t1=t1)
    s.use(STEEL, WHITE)
    bar(s, run, y - 0.026, y - 0.006, z1 - 0.001, z1 + 0.049, 0.004, t0=t0, t1=t1)


def _steel_back(s, run, posts):
    y, z = steel.END - 0.03, steel.ROWS[3][1]
    s.use(STEEL, WHITE)
    for t in posts:
        at, out = run.at(t, y), run.out(t)
        s.beam((*at, z - 0.25), (*at, z + steel.RAIL), 0.045, 0.045, (-out[0], -out[1], 0), 0.004)
    pipe(s, run, y, z + steel.RAIL + 0.02, 0.024, 7)
    s.use(STEEL, ACCENT)
    band(s, run, (y - 0.026, z + 0.16), (y - 0.026, z + 0.74))
    s.use(SHEET, ACCENT)
    band(s, run, (y + 0.026, z - 0.3), (y + 0.026, z + 0.74), 1, True, 2)
    s.use(STEEL, BOARD)
    for y, z in ((2.72, 0.09), (4.84, 0.09), (4.84, 1.2)):
        bar(s, run, y - 0.022, y + 0.022, z - 0.022, z + 0.022, 0.0)


def steel_arm(arm, first, tunnel=False, seed=71):
    s = Shape(seed + first)
    s.coat = 0.5
    places = arm.frames(first)
    for x in places:
        steel.frame(s, x)
    _steel_rows(s, arm.run, arm.aisle)
    if tunnel:
        _steel_front(s, arm.run)
    else:
        _steel_front(s, arm.run, 0.0, (arm.aisle - 0.62) / arm.long)
        if arm.half > 0.7:
            _steel_front(s, arm.run, (arm.aisle + 0.62) / arm.long, 1.0)
        steel.aisle(s.put(arm.aisle))
        s.put()
    _steel_back(s, arm.run, [x / arm.long for x in places])
    s.use(ZINC)
    a, b = places[-2], places[-1]
    s.tube([(a, 4.88, 0.12), (b, 4.88, 1.18)], 0.012, 4)
    s.tube([(a, 4.88, 1.18), (b, 4.88, 0.12)], 0.012, 4)
    return s


def steel_wedge(round_, seed=75):
    s = Shape(seed + round_)
    s.coat = 0.5
    for angle, wide in [(0.0, 1.0)] + wedge_places(round_, 3) + [(90.0, 1.0)]:
        steel.frame(s.put(0, 0, 0, -angle), 0.0, wide)
    s.put()
    for run in wedge_ways(round_):
        _steel_rows(s, run)
        _steel_front(s, run)
        _steel_back(s, run, (0.0, 0.25, 0.5, 0.75) if round_ else (0.0, 0.5))
    x = steel.END - 0.03
    s.use(STEEL, WHITE)
    s.beam((x, 0, 1.4), (x, 0, 2.65), 0.045, 0.045, (-1, 0, 0), 0.004)
    if round_:
        return s
    # Posts between its frames.
    s.use(STEEL, BOARD)
    for turn, way in ((0.0, 1), (-90.0, -1)):
        s.put(0, 0, 0, turn)
        for y, z in steel.ROWS[2:]:
            s.beam((way * 2.45, y, 0.03), (way * 2.45, y, z - 0.03), 0.05, 0.05, (0, -1, 0), 0.0,
                   ends=False)
    s.put()
    # Where two rows meet nobody can sit: boxes for what a club has to keep.
    for y, z in steel.ROWS[1:]:
        s.use(STEEL, ACCENT)
        s.box((y - 0.36, y - 0.36, z), (y + 0.24, y + 0.24, z + 0.42), 0.012, back=False)
        s.use(STEEL, WHITE)
        s.box((y - 0.38, y - 0.38, z + 0.42), (y + 0.26, y + 0.26, z + 0.45), 0.01)
    return s


# --- the upper tier -------------------------------------------------------------------------

BAND, CEILING = 2.6, 7.44


def _deck(s, run, aisle=None):
    edges = upper._edges()
    grey, rows = upper.GREY, upper.ROWS
    low = None
    for i, row in enumerate(rows):
        y0, y1, z = edges[i], edges[i + 1], row[1]
        s.use(PLATE)
        band(s, run, (y0, z), (y1 + 0.02, z), rise=2)
        if i:
            s.use(STEEL, grey)
            band(s, run, (y0, low), (y0, z))
        if i and aisle:
            s.use(STEEL, LINE)
            s.box((aisle - 0.59, y0 - 0.003, z - 0.045), (aisle + 0.59, y0 + 0.045, z + 0.004), 0.003,
                  back=False)
            s.use(PLATE)
            s.box((aisle - 0.58, y0 - 0.27, (z + low) / 2 - 0.035),
                  (aisle + 0.58, y0 + 0.02, (z + low) / 2), 0.004, back=False)
        low = z
    s.use(SHEET, grey)
    band(s, run, (plan.DECK_FRONT, plan.DECK_UNDER + 0.16), (plan.BACK, 4.80), 1, True, 2)
    y, low, top = plan.DECK_FRONT, plan.DECK_UNDER, plan.PARAPET
    s.use(STEEL, BOARD)
    band(s, run, (y, low + 0.14), (y, top - 0.03))
    s.use(STEEL, ACCENT)
    band(s, run, (y - 0.012, low), (y - 0.012, low + 0.15))
    band(s, run, (y - 0.012, low), (y + 0.05, low), 0, True)
    s.use(STEEL, grey)
    band(s, run, (y + 0.05, rows[0][1]), (y + 0.05, top), 0, True)
    s.use(STEEL, WHITE)
    bar(s, run, y - 0.035, y + 0.075, top - 0.025, top + 0.025, 0.01)
    # Thin joints between its plates.
    s.use(STEEL, upper.DARK)
    count = max(1, round(run.long(y) / 2.2))
    for i in range(count):
        t = i / count
        band(s, run, (y - 0.0015, low + 0.15), (y - 0.0015, top - 0.03), cuts=1, t0=t,
             t1=t + 0.008 / run.long(y))


def _wall(s, run, open_from=1.0):
    """The back of the stand in both paints. From `open_from` on it is open
    below, for the way in."""
    b, floor = plan.BACK, upper.ROWS[2][1]

    def cuts(share):
        return max(2, round(run.long(b) * share / 1.1))

    s.use(SHEET, ACCENT)
    band(s, run, (b + 0.04, 0.06), (b + 0.04, BAND), 1, True, 4, cuts(open_from), 0.0, open_from)
    band(s, run, (b, 0.06), (b, BAND), 1, False, 2, cuts(open_from), 0.0, open_from)
    s.use(SHEET, BOARD)
    band(s, run, (b + 0.04, BAND), (b + 0.04, CEILING), 1, True, 7, cuts(1.0))
    s.use(SHEET, upper.GREY)
    band(s, run, (b, BAND), (b, floor - 0.2), 1, False, 3, cuts(1.0))
    band(s, run, (b, floor), (b, CEILING), 1, False, 3, cuts(1.0))
    s.use(STEEL, WHITE)
    for z0, z1 in ((BAND - 0.06, BAND + 0.06), (CEILING - 0.08, CEILING + 0.02)):
        bar(s, run, b + 0.04, b + 0.07, z0, z1)


def _window(s, wide=1.3):
    """A band of blind glass in the wall, about the origin."""
    b, panes = plan.BACK, round(wide * 2 / 0.86)
    s.use(STEEL, WHITE)
    s.box((-wide, b + 0.03, 6.30), (wide, b + 0.075, 6.98), 0.006)
    s.use(GLASS, upper.PANE)
    step = (wide * 2 - 0.08) / panes
    for i in range(panes):
        s.panel((wide - 0.06 - step * i, b + 0.0775, 6.36), (-(step - 0.05), 0, 0), (0, 0, 0.56), 0)


def _roof(s, run):
    (y0, z0), (y1, z1) = plan.ROOF_FRONT, plan.ROOF_BACK

    def on(t, lift=0.0):
        return y0 + (y1 - y0) * t, z0 + (z1 - z0) * t + lift

    s.use(SHEET, upper.GREY)
    band(s, run, on(0.0), on(1.0), 1, False, 2)
    s.use(SHEET, (0.90, 0.90, 0.87))
    band(s, run, on(0.0, -0.03), on(1.0, -0.03), 1, True, 2)
    s.use(STEEL, ACCENT)
    bar(s, run, y0 - 0.0275, y0 + 0.0075, z0 - 0.12, z0 + 0.08, 0.006)
    s.use(STEEL, WHITE)
    for t in (0.16, 0.52, 0.88):
        y, z = on(t, -0.075)
        bar(s, run, y - 0.025, y + 0.025, z - 0.04, z + 0.04, 0.0)
    s.use(ZINC)
    bar(s, run, y1 - 0.01, y1 + 0.11, z1 - 0.075, z1 + 0.015, 0.02)


def _pipe_down(s, x):
    y1, z1 = plan.ROOF_BACK
    s.use(ZINC)
    s.tube([(x, y1 + 0.05, z1 - 0.06), (x, plan.BACK + 0.12, z1 - 0.35), (x, plan.BACK + 0.12, 0.05)],
           0.04, 6)


def _lamps(s, x=0.0):
    (y0, z0), (y1, z1) = plan.ROOF_FRONT, plan.ROOF_BACK
    for y, z in ((4.42, z0 + (z1 - z0) * (4.42 - y0) / (y1 - y0) - 0.16), (4.70, 4.02)):
        s.use(STEEL, upper.GREY)
        s.box((x - 0.62, y - 0.055, z), (x + 0.62, y + 0.055, z + 0.05), 0.005)
        s.use(LAMP, WHITE)
        s.box((x - 0.58, y - 0.035, z - 0.03), (x + 0.58, y + 0.035, z), 0.01)


def _wall_lamp(s, x, z=3.05):
    """A lamp on the outside of the wall, for those who come."""
    b = plan.BACK
    s.use(STEEL, upper.DARK)
    s.box((x - 0.17, b + 0.04, z + 0.045), (x + 0.17, b + 0.22, z + 0.10), 0.006)
    s.use(LAMP, WHITE)
    s.box((x - 0.14, b + 0.07, z), (x + 0.14, b + 0.19, z + 0.045), 0.012)


def _door(s, x):
    """The door behind an aisle, and the stair that leads up to it from the
    side of the stand."""
    s.put(x)
    b, (wide, high), floor = plan.BACK, upper.DOOR, upper.ROWS[2][1]
    s.use(STEEL, WHITE)
    for y0, y1 in ((b - 0.035, b - 0.004), (b + 0.044, b + 0.085)):
        for side in (-1, 1):
            a, c = sorted((side * (wide - 0.01), side * (wide + 0.07)))
            s.box((a, y0, floor), (c, y1, floor + high + 0.05), 0.005, grain=2)
        s.box((-wide - 0.07, y0, floor + high), (wide + 0.07, y1, floor + high + 0.07), 0.005)
    for side in (-1, 1):
        m = side * wide / 2
        for y, way in ((b - 0.012, 1), (b + 0.052, -1)):
            s.use(STEEL, ACCENT)
            s.panel((m - way * (wide / 2 - 0.006), y, floor + 0.01), (way * (wide - 0.012), 0, 0),
                    (0, 0, high - 0.02))
            s.use(GLASS, upper.PANE)
            s.panel((m - way * 0.13, y - way * 0.003, floor + 1.2), (way * 0.26, 0, 0), (0, 0, 0.6), 0)
    upper.stair(s)
    s.put()
    _wall_lamp(s, x, floor + high + 0.115)


def upper_arm(arm, first, tunnel=False, seed=81):
    s = Shape(seed + first)
    s.coat = 0.93
    count = max(1, round(arm.long / plan.COLUMNS))
    places = [arm.long * i / count for i in range(count)]
    edge = arm.long - plan.TUNNEL_WIDTH
    if tunnel:
        # None of them stands in the way in.
        places = [0.0, 3.6, edge - 0.12]
    for x in places[0 if first else 1:]:
        upper.column(s, x)
    _deck(s, arm.run, arm.aisle)
    _wall(s, arm.run, edge / arm.long if tunnel else 1.0)
    _roof(s, arm.run)
    upper.rail(s.put(arm.aisle))
    s.put()
    for x in (2.5, 7.5) if arm.name == "Long" else (3.3,):
        _lamps(s, x)
    if arm.name == "Short":
        _window(s.put(1.9))
        _window(s.put(4.9))
        _wall_lamp(s.put(), 3.3)
    elif tunnel:
        _window(s.put(2.0))
        _window(s.put(5.4))
        _window(s.put(8.6), 0.86)
        _wall_lamp(s.put(), 1.8)
        _wall_lamp(s, 5.4)
    else:
        _door(s, arm.aisle)
        _window(s.put(3.4))
    s.put()
    _pipe_down(s, 0.3)
    return s


def upper_wedge(round_, seed=91):
    s = Shape(seed + round_)
    s.coat = 0.93
    runs = [around(16)] if round_ else legs(3)
    # Those at both ends stand clear of the way in.
    upper.column(s, 0.12)
    upper.column(s.put(0, 0, 0, -90), -0.12)
    if round_:
        for angle in (30.0, 60.0):
            upper.column(s.put(0, 0, 0, -angle), 0.0)
    else:
        upper.column(s.put(0, 0, 0, -45), 0.0, DIAGONAL)
        upper.column(s.put(), 3.4)
        upper.column(s.put(0, 0, 0, -90), -3.4)
    s.put()
    for run in runs:
        _deck(s, run)
        _wall(s, run)
        _roof(s, run)
    if round_:
        for angle in (15.0, 45.0, 75.0):
            _lamps(s.put(0, 0, 0, -angle))
        for angle in (30.0, 60.0):
            _wall_lamp(s.put(0, 0, 0, -angle - 6), 0.0)
            _pipe_down(s.put(0, 0, 0, -angle), 0.24)
        s.put()
        for angle in (18.0, 45.0, 72.0):
            _round_window(s, runs[0], angle)
        upper.flag(s.put(0, 0, 0, -30), 0.0)
        s.put()
        return s
    for turn, way in ((0.0, 1), (-90.0, -1)):
        s.put(0, 0, 0, turn)
        _lamps(s, way * 2.0)
        _wall_lamp(s, way * 3.0)
        for x in (1.75, 5.0):
            s.put(x if way > 0 else 0.0, 0.0 if way > 0 else x, 0.0, turn)
            _window(s)
    s.put()
    _ridge(s)
    _cabin(s)
    # The mast in the corner carries the flag.
    shift = ((plan.BACK + 0.12) * DIAGONAL - 0.12 - plan.BACK) / DIAGONAL
    upper.flag(s.put(shift, shift, 0, -45), 0.0)
    s.put()
    return s


def _round_window(s, run, angle):
    """As `_window`, but it follows the wall."""
    b, half = plan.BACK, 11.0
    t0, t1 = (angle - half) / 90, (angle + half) / 90
    s.use(STEEL, WHITE)
    bar(s, run, b + 0.03, b + 0.075, 6.30, 6.98, 0.006, 6, t0, t1, True)
    s.use(GLASS, upper.PANE)
    step = (t1 - t0) / 3
    for i in range(3):
        band(s, run, (b + 0.0785, 6.36), (b + 0.0785, 6.92), 0, True, 1, 2,
             t0 + step * (i + 0.04), t0 + step * (i + 0.96))


def _ridge(s):
    """What covers the edge where the two halves of an angular roof meet."""
    (y0, z0), (y1, z1) = plan.ROOF_FRONT, plan.ROOF_BACK
    a, b = np.array((y0 - 0.02, y0 - 0.02, z0 + 0.012)), np.array((y1 + 0.05, y1 + 0.05, z1 + 0.012))
    s.use(STEEL, ACCENT)
    s.beam(a, b, 0.36, 0.03, chamfer=0.006, cuts=3)


def _cabin(s):
    """For whoever tells people over the loudspeakers what happens: in the
    corner of the upper rows, where nobody could sit."""
    x0, x1 = 4.86, plan.BACK - 0.02
    z0, middle, z1 = 4.5, 5.62, 7.06
    s.use(STEEL, BOARD)
    s.box((x0, x0, z0), (x1, x1, middle), 0.01, back=False)
    s.use(STEEL, WHITE)
    s.box((x0 - 0.05, x0 - 0.05, middle), (x1, x1, middle + 0.05), 0.01)
    half = (x0 + x1) / 2
    for x, y in ((x0, x0), (x1 - 0.06, x0), (x0, x1 - 0.06), (half, x0), (x0, half)):
        s.box((x, y, middle + 0.05), (x + 0.06, y + 0.06, z1), 0.004, grain=2, back=False)
    s.use(GLASS, upper.PANE)
    s.panel((x0, x0 + 0.03, middle + 0.05), (x1 - x0, 0, 0), (0, 0, z1 - middle - 0.05), 0, (2, 1))
    s.panel((x0 + 0.03, x1, middle + 0.05), (0, x0 - x1, 0), (0, 0, z1 - middle - 0.05), 0, (2, 1))
    s.use(STEEL, ACCENT)
    s.box((x0 - 0.16, x0 - 0.16, z1), (x1, x1, z1 + 0.09), 0.012)
    s.use(STEEL, upper.DARK)
    at = np.array((x0 - 0.05, x0 - 0.05, z1 - 0.12))
    for way in (unit((-1.0, 0.25, 0)), unit((0.25, -1.0, 0))):
        s.tube([at, at + way * 0.12, at + way * 0.30], [0.045, 0.06, 0.16], 9)


LOOKS = {"Planks": (planks_arm, planks_wedge), "Steel": (steel_arm, steel_wedge),
         "Upper": (upper_arm, upper_wedge)}


def arm(look, name, right, tunnel=False):
    """An arm for the right or the left end of a stand; the latter has still to
    be turned round. Only the upper tier goes on over the way in."""
    return LOOKS[look][0](Arm(name, tunnel and look != "Upper"), right, tunnel)


def wedge(look, round_):
    return LOOKS[look][1](round_)
