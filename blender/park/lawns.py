# SPDX-License-Identifier: GPL-2.0-or-later
"""The ground of the park: lawns that swell a little, winding paths of gravel
between low iron edges, beds of dug earth, the banks of the pond, and the
streets outside. Imported by outing.py."""
import math

import numpy as np
from mathutils import geometry

import ashore
import walks as w

IRON = (0.3, 0.34, 0.31)
STONE = (0.95, 0.93, 0.88)


# --- what lies flat -----------------------------------------------------------------------

def cut(lines, loops, spacing, box):
    """Triangles that cover a box and have edges along all `lines` and around
    all closed `loops`. Returns the points and the corners of each."""
    x0, x1, z0, z1 = box
    points, edges = [], []

    def chain(line, closed):
        line = [q for q in line if x0 <= q[0] <= x1 and z0 <= q[1] <= z1]
        if len(line) < 2:
            return
        first = len(points)
        points.extend((float(q[0]), float(q[1])) for q in line)
        edges.extend((first + i, first + i + 1) for i in range(len(line) - 1)
                     if np.hypot(*(np.subtract(line[i], line[i + 1]))) < 3.0)
        if closed:
            edges.append((len(points) - 1, first))

    for line in lines:
        chain(line, False)
    for loop in loops:
        chain(loop, True)
    drawn = np.array(points)
    xs, zs = np.linspace(x0, x1, round((x1 - x0) / spacing) + 1), np.linspace(z0, z1, round((z1 - z0) / spacing) + 1)
    for i, x in enumerate(xs):
        for j, z in enumerate(zs):
            rim = i in (0, len(xs) - 1) or j in (0, len(zs) - 1)
            at = (x, z) if rim else (x + spacing * 0.24 * (1 if j % 2 else -1), z)
            # No slivers beside a line.
            if rim or np.hypot(*(drawn - at).T).min() > spacing * 0.36:
                points.append(at)
    found = geometry.delaunay_2d_cdt([tuple(q) for q in points], edges, [], 0, 1e-4)
    return np.array([tuple(q) for q in found[0]]), found[2]


def ground(kit):
    """Everything around the cage that one walks on. One chart of light has it
    all: tufts of grass and flowers look their light up there."""
    x0, x1, z0, z1 = w.LIT
    here = ashore._chart(kit, x1 - x0, z1 - z0, 10.5)
    lines = []
    for line, wide in w.LINES:
        lines += [w.beside(line, s * wide / 2) for s in (-1, 1)]
    beds = [w.oval(*bed[:5]) for bed in w.BEDS]
    circles = [w.circle(*w.BANDSTAND, w.PLAZA)] + [w.circle(*w.DIAL, r) for r in w.ROUND[1:]]
    trees = [w.circle(x, z, 1.15, 0.4) for x, z in w.OLD_TREES]
    X, Z = w.CAGE_X - 0.3, w.CAGE_Z - 0.3
    cage = [(-X, -Z), (X, -Z), (X, Z), (-X, Z)]
    points, faces = cut(lines, [w.BANK, ring(), cage, *beds, *circles, *trees], 1.9, w.LIT)
    corners = [f for f in faces if len(f) == 3]
    middle = np.array([points[list(f)].mean(0) for f in corners])
    x, z = middle.T
    hole = (np.abs(x) < X) & (np.abs(z) < Z) | w.inside(w.BANK, x, z)
    path = w.on_path(x, z)
    dug = np.zeros(len(corners), dtype=bool)
    for bed in beds:
        dug |= w.inside(bed, x, z)
    far = np.hypot(x - w.DIAL[0], z - w.DIAL[1])
    dug |= ((far < w.ROUND[1]) | (far > w.ROUND[3]) & (far < w.ROUND[4])) & ~path
    for tx, tz in w.OLD_TREES:
        dug |= np.hypot(x - tx, z - tz) < 1.15
    plaza = np.hypot(x - w.BANDSTAND[0], z - w.BANDSTAND[1]) < w.PLAZA
    tall = w.height(points[:, 0], points[:, 1])
    # Dug earth lies a little higher than the lawn, paths a little lower.
    for kind, mine, layer, paint, more in (
            ("lawn", ~hole & ~path & ~dug, "lawn", (1, 1, 1), 0.0),
                                           ("path", ~hole & path & ~plaza, "gravel", (1, 1, 1), 0.0),
            ("plaza", ~hole & plaza, "flags", (1, 1, 1), 0.0), ("bed", ~hole & dug, "earth", (1, 1, 1), 0.03)):
        kit.use(layer, paint)
        used = [f for f, m in zip(corners, mine) if m]
        order = sorted({i for f in used for i in f})
        place = {i: k for k, i in enumerate(order)}
        flat, uv, light = [], [], []
        for f in used:
            a, b, c = points[list(f)]
            # Seen from above.
            turn = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            f = f if turn < 0 else f[::-1]
            flat.append([place[i] for i in f])
            for i in f:
                px, pz = points[i]
                uv.append((px, -pz))
                light.append((px - x0, z1 - pz))
        kit.density = 1.0
        kit.add([(points[i][0], tall[i] + more + _uneven(*points[i]), points[i][1]) for i in order], flat, uv, light,
                [here - len(kit.charts)] * len(flat), [])
    outside(kit)


def _uneven(x, z):
    return 0.008 * (math.sin(x * 0.83 + z * 0.41) + 0.6 * math.sin(x * 0.31 - z * 1.3) - 1.0)


def ring():
    """The edge of the gravel around the cage, with round corners."""
    out, r = [], 2.6
    for sx, sz, first in ((1, 1, 0.0), (1, -1, 90.0), (-1, -1, 180.0), (-1, 1, 270.0)):
        for a in np.linspace(first, first + 90.0, 7):
            a = math.radians(a)
            out.append((sx * (w.RING_X - r) + math.sin(a) * r, sz * (w.RING_Z - r) + math.cos(a) * r))
    line = [np.array(out[0])]
    for a, b in zip(out, out[1:] + out[:1]):
        a, b = np.array(a), np.array(b)
        count = max(1, round(np.linalg.norm(b - a) / 1.6))
        line += [a + (b - a) * (i + 1) / count for i in range(count)]
    return np.array(line[:-1])


def outside(kit):
    """Lawn up to the railings, the streets behind them, and fields."""
    x0, x1, z0, z1 = w.LIT
    far, end, near = w.FAR, w.END, w.NEAR
    walk, road = 2.6, 7.4
    out = 120.0

    def lay(box, layer, y, density, cell=6.0, paint=(1, 1, 1)):
        a, c, d, e = box
        chart = ashore._chart(kit, c - a, e - d, density)
        ashore._piece(kit, chart, (a, e), box, layer, cell=cell, y=y, paint=paint)

    for box in ((-end, end, far, z0), (-end, x0, z0, z1), (x1, end, z0, z1), (-end, end, z1, near)):
        lay(box, "lawn", w.GROUND - 0.02, 1.6)
    # Pavement and street on all sides.
    lay((-out, out, far - walk, far), "flags", 0.02, 1.2)
    lay((-out, out, far - walk - road, far - walk), "asphalt", -0.08, 1.2)
    lay((-out, out, w.FAR_FRONT - 12.0, far - walk - road), "flags", 0.02, 0.8)
    lay((-out, out, near, near + walk), "flags", 0.02, 1.2)
    lay((-out, out, near + walk, near + walk + road), "asphalt", -0.08, 1.2)
    lay((-out, out, near + walk + road, w.NEAR_FRONT + 12.0), "flags", 0.02, 0.8)
    for s in (-1, 1):
        for a, c, layer, y in ((end, end + walk, "flags", 0.02), (end + walk, end + walk + road, "asphalt", -0.08),
                               (end + walk + road, w.END_FRONT + 12.0, "flags", 0.02)):
            a, c = sorted((s * a, s * c))
            lay((a, c, far, near), layer, y, 1.2)
        a, c = sorted((s * (w.END_FRONT + 12.0), s * out))
        lay((a, c, far, near), "lawn", -0.1, 0.4, 20.0)
    for box, paint in (((-420, 420, -420, w.FAR_FRONT - 12.0), (0.95, 0.95, 0.78)),
                       ((-420, 420, w.NEAR_FRONT + 12.0, 420), (0.95, 0.95, 0.78)),
                       ((-420, -out, w.FAR_FRONT - 12.0, w.NEAR_FRONT + 12.0), (1.0, 0.95, 0.7)),
                       ((out, 420, w.FAR_FRONT - 12.0, w.NEAR_FRONT + 12.0), (0.9, 0.95, 0.8))):
        lay(box, "lawn", -0.14, 0.15, 60.0, paint)


# --- banks --------------------------------------------------------------------------------------

def _inward(line):
    """Towards the middle of a closed line, for each of its points."""
    way = np.roll(line, -1, 0) - np.roll(line, 1, 0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    side = np.stack([-way[:, 1], way[:, 0]], -1)
    probe = line + side * 0.3
    return side * np.where(w.inside(line, probe[:, 0], probe[:, 1]), 1.0, -1.0)[:, None]


def built_bank():
    """Which points of the bank have coping stones: in front of the bandstand."""
    x, z = w.BANK.T
    return (x > -3.4) & (x < 8.3) & (z < -30.0)


def banks(walls):
    """Down to the water: turf, then earth, and a wall in front of the
    bandstand."""
    line = w.BANK
    side = _inward(line)
    count = len(line)
    stone = built_bank()
    walls.density = 0.0
    # The foot just under the water: mirrored there, it must not look out of it.
    shape = [(0.0, 0.0), (0.14, -0.05), (0.3, -0.2), (0.44, w.WATER - w.GROUND - 0.012)]
    for i in range(count):
        j = (i + 1) % count
        a, b = line[i], line[j]
        sa, sb = side[i], side[j]
        if stone[i] and stone[j]:
            continue
        rows = []
        for k, (out, drop) in enumerate(shape):
            wob = [0.0 if k in (0, 3) else 0.05 * math.sin(n * 1.9 + k) + 0.03 * math.sin(n * 4.1) for n in (i, j)]
            rows.append([(*(a + sa * (out + wob[0])), drop), (*(b + sb * (out + wob[1])), drop)])
        # Seen from the water.
        for k, (layer, paint) in enumerate((("lawn", (0.95, 0.95, 0.8)), ("lawn", (0.8, 0.76, 0.58)),
                                            ("earth", (0.9, 0.86, 0.8)))):
            walls.use(layer, paint)
            quad = [rows[k][0], rows[k][1], rows[k + 1][1], rows[k + 1][0]]
            p = [(q[0], w.GROUND + q[2], q[1]) for q in quad]
            turn = np.cross(np.subtract(p[1], p[0]), np.subtract(p[3], p[0]))
            inward = np.array((sa[0], 0.2, sa[1]))
            order = [0, 1, 2, 3] if turn @ inward > 0 else [3, 2, 1, 0]
            walls.add(p, [order], [(p[n][0] + p[n][2], p[n][1] * 1.3 + k) for n in order])
    # The wall: blocks of granite under a coping.
    some = [i for i in range(count) if stone[i]]
    walls.density = 9.0
    for i in some[:-1]:
        a, b = line[i], line[(i + 1) % count]
        m, turn = (a + b) / 2, -math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        long = np.linalg.norm(b - a)
        s = 1 if side[i] @ (math.sin(math.radians(turn)), math.cos(math.radians(turn))) > 0 else -1
        with walls.at(m[0], 0.0, m[1], turn=turn):
            walls.use("granite", STONE).shade(0.08)
            walls.box((-long / 2 - 0.02, w.WATER - 0.07, s * 0.02), (long / 2 + 0.02, -0.06, -s * 0.3), 0.0, 0)
            if i % 2 == 0:
                walls.use("granite", (1.0, 0.98, 0.94)).shade(0.07)
                walls.box((-long / 2 + 0.006, -0.07, s * 0.07), (1.5 * long - 0.006, 0.05, -s * 0.38), 0.018, 0)


def edging(kit):
    """Low iron along every path, bent hoops around the round garden."""
    kit.density = 0.0
    runs = []
    for line, wide in w.LINES:
        for s in (-1, 1):
            runs.append((w.beside(line, s * wide / 2), False))
    runs.append((ring(), True))
    runs += [(w.circle(*w.DIAL, r), True) for r in w.ROUND[2:4]]
    for line, closed in runs:
        order = list(line) + [line[0]] if closed else list(line)
        ends = np.array(order)
        m = (ends[1:] + ends[:-1]) / 2
        # None where two paths meet, and none where nobody sees it.
        free = ~w.on_path(m[:, 0], m[:, 1], -0.12) & (np.abs(m[:, 0]) < 46.0) & (m[:, 1] > -60.0) & (m[:, 1] < 27.0)
        run = []
        for i, good in enumerate(list(free) + [False]):
            if good:
                run.append(i)
                continue
            if len(run) > 1:
                _edge(kit, ends[run[0]:run[-1] + 2])
            run = []


def _edge(kit, line):
    # Straight stretches need few pieces.
    keep = [0]
    for i in range(1, len(line) - 1):
        a, b, c = line[keep[-1]], line[i], line[i + 1]
        bend = abs(np.cross(b - a, c - b)) / max(np.linalg.norm(b - a) * np.linalg.norm(c - b), 1e-9)
        if bend > 0.07 or np.linalg.norm(b - a) > 2.2:
            keep.append(i)
    line = line[[*keep, len(line) - 1]]
    way = np.gradient(line, axis=0)
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
    side = np.stack([-way[:, 1], way[:, 0]], -1) * 0.014
    low = [w.high(*q) for q in line]
    kit.use("plain", IRON)
    rows = [[(q[0] + e * d[0], y + top, q[1] + e * d[1]) for q, d, y in zip(line, side, low)]
            for e, top in ((1, -0.03), (1, 0.06), (-1, 0.06), (-1, -0.03))]
    kit.surface(rows)
