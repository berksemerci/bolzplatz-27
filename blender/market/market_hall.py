# SPDX-License-Identifier: GPL-2.0-or-later
"""The town hall with its steps and its balcony, the front of the café, and
the church behind the roofs. Imported by market_gathered.py. Each stands with
the middle of its front on the origin and faces positive z."""
import math

import numpy as np

import ashore
import buildings as b
import fronts
import homes
import market_houses as houses
import market_plan as p

SAND = houses.SAND
STONE = ("concrete", "own", SAND)
LOOK = ("plaster", "wall_2", (1.0, 1.0, 1.0))
COPPER = (0.55, 0.78, 0.68)


def _arched_window(kit, x, y, wide, high, z=-0.16, doors=False):
    """A window whose top is round, with its frame."""
    half, rise = wide / 2, wide / 2
    top = [(x + half * math.cos(a), y + high - rise + rise * math.sin(a)) for a in np.linspace(0, math.pi, 9)]
    ring = [(x - half, y), (x + half, y), *top]
    first, dim, warm = kit.between(0.1, 0.5), kit.between(0.0, 0.4), kit.between(0.0, 1.0)
    kit.use("plain", (first, dim, warm), "lit")
    kit.add([(*q, z) for q in ring], [list(range(len(ring)))], ring)
    kit.use("plain", houses.WHITE)
    path = [(x + half, y), *top, (x - half, y)]
    for q, r in zip(path, path[1:]):
        kit.beam((*q, z + 0.02), (*r, z + 0.02), 0.07, 0.12, 0.0)
    kit.box((x - 0.03, y, z), (x + 0.03, y + high - rise, z + 0.04), 0.0, 1)
    for part in ((0.33, 0.66) if not doors else (0.3,)):
        at = y + (high - rise) * part
        kit.box((x - half, at - 0.02, z), (x + half, at + 0.02, z + 0.035), 0.0, 0)
    at = y + high - rise
    kit.box((x - half, at - 0.035, z), (x + half, at + 0.035, z + 0.05), 0.0, 0)
    for a in (0.33, 0.67):
        kit.beam((x, at, z + 0.02), (x + half * 0.95 * math.cos(a * math.pi), at + rise * 0.95 * math.sin(a * math.pi),
                                     z + 0.02), 0.03, 0.03, 0.0)


def _far_arch(kit, x, y, wide, high, z):
    """Nothing but the glass of one."""
    half = wide / 2
    ring = [(x - half, y), (x + half, y)] + [(x + half * math.cos(a), y + high - half + half * math.sin(a))
                                             for a in np.linspace(0, math.pi, 7)]
    kit.use("plain", (kit.between(0.1, 0.5), 0.5, 1.0), "lit")
    kit.add([(*q, z) for q in ring], [list(range(len(ring)))], ring)


def _steps(kit, half, count, rise, tread):
    """A flight of steps whose corners are cut, up to `count * rise`, in front
    of positive z 0."""
    for i in range(count):
        out = (count - i) * tread + 0.75
        wide = half + (count - i) * tread * 0.9
        kit.use("concrete", SAND).shade(0.05)
        y0, y1 = i * rise, (i + 1) * rise
        cut = min(0.9, out * 0.55)
        ring = [(-wide, 0.0), (wide, 0.0), (wide, out - cut), (wide - cut, out), (-wide + cut, out), (-wide, out - cut)]
        pts = [(x, y0, z) for x, z in ring] + [(x, y1, z) for x, z in ring]
        k = len(ring)
        faces = [list(range(k, 2 * k))[::-1]] + [[(j + 1) % k, j, j + k, (j + 1) % k + k] for j in range(1, k)]
        kit.solid(pts, faces, 0.0, 0)


def _baluster(kit, tall=0.62):
    kit.turned([(0.05, 0.0), (0.05, 0.04), (0.03, 0.08), (0.055, tall * 0.34), (0.03, tall * 0.7), (0.045, tall - 0.05),
                (0.05, tall)], 7)


def _balcony(kit, half, y, out):
    """A balcony on four consoles, with balusters of stone and flowers."""
    kit.use("concrete", SAND)
    for i in range(4):
        x = -half + 0.5 + i * (2 * half - 1.0) / 3
        kit.solid([(x + sx * 0.14, yy, zz) for sx in (1, -1) for yy, zz in ((y - 1.0, 0.0), (y - 0.75, 0.3),
                                                                            (y - 0.2, out * 0.8), (y, out * 0.86),
                                                                            (y, 0.0))],
                  [[4, 3, 2, 1, 0], [5, 6, 7, 8, 9], [0, 1, 6, 5], [1, 2, 7, 6], [2, 3, 8, 7], [3, 4, 9, 8],
                   [4, 0, 5, 9]], 0.02)
    kit.box((-half - 0.06, y, -0.1), (half + 0.06, y + 0.1, out + 0.06), 0.02, 0)
    kit.box((-half, y + 0.1, -0.1), (half, y + 0.2, out), 0.015, 0)
    top = y + 0.2
    for a, c in (((-half + 0.1, out - 0.12), (half - 0.1, out - 0.12)), ((-half + 0.1, 0.05), (-half + 0.1,
            out - 0.12)),
                 ((half - 0.1, 0.05), (half - 0.1, out - 0.12))):
        long = math.hypot(c[0] - a[0], c[1] - a[1])
        count = max(3, round(long / 0.24))
        for i in range(1, count):
            t = i / count
            kit.use("concrete", SAND)
            with kit.at(a[0] + (c[0] - a[0]) * t, top, a[1] + (c[1] - a[1]) * t):
                _baluster(kit)
        kit.use("concrete", SAND)
        kit.beam((a[0], top + 0.68, a[1]), (c[0], top + 0.68, c[1]), 0.22, 0.13, 0.015)
    for x in (-half + 0.1, 0.0, half - 0.1):
        kit.box((x - 0.14, top, out - 0.26), (x + 0.14, top + 0.82, out + 0.02), 0.015, 1)
    for x in (-half * 0.5, half * 0.5):
        with kit.at(x, top + 0.45, out + 0.1):
            houses.flower_box(kit, half * 0.86, 28)


def _shield(kit, x, y, z):
    """The arms of a town that is on no map: a tree on a field."""
    with kit.at(x, y, z):
        outline = [(0.0, -0.62), (0.36, -0.36), (0.48, 0.0), (0.48, 0.52), (-0.48, 0.52), (-0.48, 0.0), (-0.36, -0.36)]
        kit.use("concrete", SAND)
        kit.prism([(q * 1.16, r * 1.14) for q, r in outline], 0.0, 0.07, 0.0, 0)
        kit.use("plain", (1, 1, 1), "accent")
        kit.prism(outline, 0.07, 0.1, 0.0, 0)
        kit.use("plain", (0.94, 0.9, 0.8))
        kit.box((-0.045, -0.36, 0.1), (0.045, 0.06, 0.12), 0.0, 1)
        for q, r, size in ((-0.15, 0.1, 0.16), (0.15, 0.1, 0.16), (0.0, 0.28, 0.17)):
            with kit.at(q, r, 0.1, tilt=90):
                kit.turned([(size, 0.0), (size, 0.02), (0.0, 0.02)], 9)


def _attic(kit, y):
    """A gable with scrolls over the middle of the cornice, with the arms."""
    half, rise = 2.3, 2.5
    right = [(half, 0.0), (half, 0.25)]
    right += [(1.05 + (half - 1.05) * (1 - math.sin(t)), 0.25 + 1.35 * (1 - math.cos(t)))
              for t in np.linspace(0.15, math.pi / 2, 7)]
    right += [(1.05, 1.85), (1.2, 1.85), (1.2, 1.97)]
    right += [(1.1 * math.cos(a), 1.97 + (rise - 1.97) * math.sin(a)) for a in np.linspace(0.3, math.pi / 2, 5)]
    outline = right + [(-x, h) for x, h in right[-2::-1]]
    layer, by, paint = LOOK
    kit.use(layer, paint, by)
    kit.prism([(x, y + h) for x, h in outline], -0.3, 0.1, 0.0, 0)
    for q, r in zip(outline, outline[1:]):
        kit.use("concrete", SAND)
        kit.beam((q[0], y + q[1], -0.1), (r[0], y + r[1], -0.1), 0.52, 0.11, 0.0)
    with kit.at(0.0, y + rise, -0.1):
        kit.turned([(0.12, 0.0), (0.16, 0.07), (0.06, 0.16), (0.17, 0.33), (0.12, 0.47), (0.0, 0.55)], 9)
    _shield(kit, 0.0, y + 0.95, 0.1)


def _banner(kit, x, y, wide=0.62, long=2.7):
    """A long flag that hangs flat before the front, in the colour of the
    ground, from a rod on two hooks."""
    half = wide / 2
    kit.use("plain", (0.85, 0.68, 0.32))
    kit.tube([(x - half - 0.09, y, 0.3), (x + half + 0.09, y, 0.3)], 0.022, 6)
    for s in (-1, 1):
        kit.tube([(x + s * half, y, 0.3), (x + s * half, y + 0.05, 0.0)], 0.014, 4)
        with kit.at(x + s * (half + 0.11), y, 0.3):
            kit.turned([(0.0, -0.045), (0.045, 0.0), (0.0, 0.045)], 7)
    for i in range(3):
        kit.use("canvas", (1, 1, 1) if i != 1 else (0.95, 0.92, 0.84), "accent" if i != 1 else "own")
        x0, x1 = x - half + wide * i / 3, x - half + wide * (i + 1) / 3
        tips = [(0.0, 0.16), (0.16, 0.16), (0.16, 0.0)][i]
        rows = []
        for t in np.linspace(1.0, 0.0, 7):
            row = []
            for q, tip in ((x0, tips[0]), (x1, tips[1])):
                down = long * t - tip * (t == 1.0)
                row.append((q, y - down, 0.3 + 0.045 * math.sin(t * 9 + q * 3) * t + 0.02 * math.sin(q * 11)))
            rows.append(row)
        kit.surface(rows)
        kit.surface([[(q[0], q[1], q[2] - 0.012) for q in row] for row in rows], flip=True)


def hall(walls, kit, near=True):
    """The town hall: five bays wide, the middle three drawn together over a
    flight of steps."""
    half, bay = (p.HALL[1] - p.HALL[0]) / 2, (p.HALL[1] - p.HALL[0] - 0.9) / 5
    ground, first, eave = 4.75, 5.05, 12.3
    xs = [(i - 2) * bay for i in range(5)]
    dense = 9.0
    layer, by, paint = LOOK
    floor = 0.84
    # The ground floor: stone in deep courses, with round openings.
    openings = []
    with kit.light(dense):
        kit.use("concrete", SAND)
        arches = []
        for i, x in enumerate(xs):
            w, top = (0.95, 3.85) if i != 2 else (1.15, 4.15)
            low = floor + (0.95 if i != 2 else 0.0)
            openings.append((x, w, low, top))
        points, faces, uv, light = [], [], [], []

        def face(ring):
            faces.append(list(range(len(points), len(points) + len(ring))))
            points.extend((x, y, 0.0) for x, y in ring)
            uv.extend(ring)
            light.extend((x + half, y) for x, y in ring)

        edge = -half
        for x, w, low, top in openings:
            right = x + bay / 2 if x < xs[-1] - 0.1 else half
            arch = [(x - w * math.cos(t), top - w + w * math.sin(t)) for t in np.linspace(0, math.pi, 11)]
            face([(edge, 0), (x - w, 0), (x - w, ground), (edge, ground)])
            face([(x + w, 0), (right, 0), (right, ground), (x + w, ground)])
            face([(x - w, 0), (x + w, 0), (x + w, low), (x - w, low)])
            for q, r in zip(arch, arch[1:]):
                face([q, r, (r[0], ground), (q[0], ground)])
            arches.append((x, w, low, top, arch))
            edge = right
        kit.add(points, faces, uv, light, [0] * len(faces), [(2 * half, ground)])
    with kit.light(0.0):
        for i, (x, w, low, top, arch) in enumerate(arches):
            path = [(x - w, low), *arch, (x + w, low), (x - w, low)]
            kit.use("concrete", SAND)
            for q, r in zip(path, path[1:]):
                long = math.hypot(r[0] - q[0], r[1] - q[1])
                kit.add([(*r, 0.0), (*q, 0.0), (*q, -0.4), (*r, -0.4)], [[0, 1, 2, 3]],
                        [(long, 0), (0, 0), (0, 0.4), (long, 0.4)])
            mid = np.array([x, top - w])
            for k in range(10):
                q, r = np.array(arch[k]), np.array(arch[k + 1])
                out = 0.42 if k not in (4, 5) else 0.55
                u, v = mid + (q - mid) * (1 + out / w), mid + (r - mid) * (1 + out / w)
                kit.use("concrete", SAND).shade(0.08)
                kit.prism([tuple(q), tuple(r), tuple(v), tuple(u)], 0.0, 0.07, 0.0, 0)
            if i != 2:
                _arched_window(kit, x, low, 2 * w, top - low, -0.34)
                kit.use("concrete", SAND)
                kit.box((x - w - 0.14, low - 0.16, -0.2), (x + w + 0.14, low, 0.13), 0.02, 0)
            else:
                _arched_window(kit, x, low + 2.35, 2 * w, top - low - 2.35, -0.38, doors=True)
                for s in (-1, 1):
                    x0, x1 = sorted((x, x + s * w))
                    kit.use("timber", (0.42, 0.28, 0.2))
                    kit.box((x0 + 0.01, low, -0.4), (x1 - 0.01, low + 2.4, -0.3), 0.0, 1)
                    for e, f in ((0.18, 0.8), (0.95, 1.5), (1.65, 2.25)):
                        kit.use("timber", (0.52, 0.36, 0.25))
                        kit.box((x0 + 0.16, low + e, -0.3), (x1 - 0.16, low + f, -0.265), 0.0, 1)
                    kit.use("plain", (0.85, 0.68, 0.32))
                    with kit.at(x + s * 0.12, low + 1.12, -0.26):
                        kit.turned([(0.0, -0.04), (0.04, 0.0), (0.0, 0.04)], 7)
        # Courses cut into the stone.
        kit.use("concrete", tuple(k * 0.66 for k in SAND))
        for y in np.arange(0.55, ground - 0.3, 0.52):
            edge = -half
            for x, w, low, top, _ in arches:
                over = y - (top - w)
                reach = w + 0.43 if low - 0.2 < y <= top - w else (
                    math.sqrt(max(0.0, (w + 0.42) ** 2 - over * over)) if over > 0 else 0.0)
                if reach <= 0.0:
                    continue
                houses._flat(kit, edge, y - 0.018, x - reach, y + 0.018, 0.006)
                edge = x + reach
            houses._flat(kit, edge, y - 0.018, half, y + 0.018, 0.006)
        kit.use("concrete", SAND)
        kit.box((-half - 0.05, 0.0, -0.1), (xs[2] - 1.6, 0.5, 0.12), 0.02, 0)
        kit.box((xs[2] + 1.6, 0.0, -0.1), (half + 0.05, 0.5, 0.12), 0.02, 0)
        kit.box((-half - 0.08, ground - 0.02, -0.1), (half + 0.08, ground + 0.2, 0.16), 0.02, 0)
    # The floors above: tall windows, then lower ones.
    panes = [(x, first + 0.25, 1.35, 2.75) for x in xs] + [(x, 9.25, 1.2, 1.9) for x in xs]
    with kit.light(dense):
        houses.wall(kit, -half, half, ground, eave, [(x - w / 2, y, x + w / 2, y + h) for x, y, w, h in panes],
                    look=LOOK, deep=0.24)
    for x, y, w, h in panes:
        tall = h > 2.0
        houses.window(kit, x, y, w, h, -0.2, 4 if tall else 3, False)
        with kit.light(0.0):
            homes.curtains(kit, x, y, w, h, -0.2)
            kit.use("concrete", SAND)
            t = 0.2
            for x0, y0, x1, y1 in ((x - w / 2 - t, y, x - w / 2, y + h), (x + w / 2, y, x + w / 2 + t, y + h),
                                   (x - w / 2 - t, y + h, x + w / 2 + t, y + h + t),
                                   (x - w / 2 - t - 0.05, y - 0.16, x + w / 2 + t + 0.05, y)):
                kit.box((x0, y0, -0.02), (x1, y1, 0.07), 0.0)
            if tall:
                # Gables over the tall ones, pointed and round by turns.
                top = y + h + t
                i = round(x / bay) + 2
                kit.box((x - w / 2 - t - 0.12, top, 0.0), (x + w / 2 + t + 0.12, top + 0.12, 0.2), 0.0, 0)
                reach = w / 2 + t + 0.12
                if i % 2 == 0:
                    shape = [(x - reach, top + 0.12), (x + reach, top + 0.12), (x, top + 0.62)]
                else:
                    shape = [(x - reach, top + 0.12), (x + reach, top + 0.12)] + [
                        (x + reach * math.cos(a), top + 0.12 + 0.46 * math.sin(a))
                        for a in np.linspace(0.25, math.pi - 0.25, 7)]
                kit.prism(shape, 0.0, 0.16, 0.0, 0)
    with kit.light(0.0):
        # Flat pillars over both floors, and the cornice.
        for i in range(6):
            x = (i - 2.5) * bay
            x = max(-half + 0.24, min(half - 0.24, x))
            kit.use("concrete", SAND)
            kit.box((x - 0.2, ground + 0.2, -0.02), (x + 0.2, eave - 0.62, 0.1), 0.0, 1)
            kit.box((x - 0.27, ground + 0.2, -0.02), (x + 0.27, ground + 0.55, 0.15), 0.0, 0)
            kit.box((x - 0.27, eave - 0.86, -0.02), (x + 0.27, eave - 0.6, 0.16), 0.0, 0)
        kit.box((-half - 0.06, eave - 0.6, -0.02), (half + 0.06, eave - 0.2, 0.14), 0.0, 0)
        kit.box((-half - 0.2, eave - 0.2, -0.3), (half + 0.2, eave, 0.42), 0.02, 0)
        for i in range(25):
            x = -half + 0.16 + i * (2 * half - 0.32) / 24
            kit.box((x - 0.08, eave - 0.38, 0.1), (x + 0.08, eave - 0.2, 0.34), 0.0, 1)
        _balcony(kit, bay * 1.2, first - 0.2, 1.3)
        _attic(kit, eave)
        for s in (-1, 1):
            _banner(kit, s * bay * 1.5, 8.75, long=3.1)
            for y in (3.35,):
                with kit.at(s * 1.95, y, 0.06):
                    b.wall_lamp(kit)
        # The steps, and a stone ball at each end.
        _steps(kit, 1.9, 6, floor / 6, 0.34)
        for s in (-1, 1):
            with kit.at(s * 4.2, 0.0, 1.35):
                kit.use("concrete", SAND)
                kit.box((-0.3, 0.0, -0.3), (0.3, 0.75, 0.3), 0.03, 1)
                kit.box((-0.36, 0.75, -0.36), (0.36, 0.85, 0.36), 0.02, 0)
                kit.turned([(0.16, 0.85), (0.12, 0.92), (0.27, 1.05), (0.33, 1.22), (0.27, 1.39), (0.12, 1.5),
                            (0.0, 1.53)], 12)
    # The sides and the back.
    for s, turn in ((1, 90), (-1, -90)):
        with kit.at(s * half, 0.0, -6.0, turn=turn), kit.light(2.0):
            houses.wall(kit, -6.0, 6.0, 0.0, eave, look=LOOK)
    with kit.at(0.0, 0.0, -12.0, turn=180), kit.light(0.8):
        houses.wall(kit, -half, half, 0.0, eave, look=LOOK)
    _roof(kit, half + 0.2, eave, 12.0)


def _roof(kit, half, eave, deep):
    """A steep roof with four sides, its dormers, and a small turret with a
    bell."""
    high, flat = 4.6, 3.2
    tint = houses.ROOFS[1]
    z0, z1, m = 0.3, -deep - 0.2, -deep / 2
    y = eave + high
    with kit.light(3.0):
        kit.use("slates", tint)
        kit.surface([[(-half, eave, z0), (half, eave, z0)], [(-half + flat, y, m), (half - flat, y, m)]])
        kit.surface([[(half, eave, z1), (-half, eave, z1)], [(half - flat, y, m), (-half + flat, y, m)]])
        for s in (-1, 1):
            side = [(s * half, eave, z0), (s * half, eave, z1), (s * (half - flat), y, m)]
            kit.add(side if s > 0 else side[::-1], [[0, 1, 2]], [(0, 0), (deep, 0), (deep / 2, 5.0)][::s])
    with kit.light(0.0):
        kit.use("slates", tuple(k * 0.86 for k in tint))
        kit.tube([(-half + flat, y, m), (half - flat, y, m)], 0.13, 6)
        for s in (-1, 1):
            for z in (z0, z1):
                kit.tube([(s * half, eave, z), (s * (half - flat), y, m)], 0.1, 5)
        for x in (-4.3, 4.3):
            homes.dormer(kit, x, eave + 0.1, True, tint)
        with kit.at(0.0, y - 0.3, m):
            for turn in (0, 90, 180, 270):
                with kit.at(turn=turn):
                    kit.use("plain", houses.WHITE)
                    kit.box((-0.95, 0.0, 0.85), (0.95, 0.9, 0.95), 0.0)
                    for x in (-0.86, 0.86):
                        kit.box((x - 0.1, 0.9, 0.76), (x + 0.1, 2.3, 0.96), 0.0, 1)
                    kit.box((-0.96, 2.3, 0.72), (0.96, 2.55, 1.02), 0.0, 0)
            kit.use("slates", COPPER)
            kit.turned([(1.34, 2.5), (1.2, 2.72), (0.78, 3.1), (0.86, 3.5), (0.72, 3.95), (0.3, 4.35), (0.1, 4.9),
                        (0.03, 6.0)], 8, 22.5)
            kit.use("plain", (0.86, 0.7, 0.34))
            kit.turned([(0.03, 5.9), (0.16, 6.1), (0.03, 6.3), (0.02, 6.9), (0.0, 6.95)], 8)
            kit.use("iron", (0.8, 0.66, 0.42))
            kit.turned([(0.42, 1.25), (0.36, 1.35), (0.26, 1.7), (0.14, 1.86), (0.0, 1.9)], 12)


# --- the café ------------------------------------------------------------------------------------

def cafe_ground(walls, kit, half, high):
    """Its ground floor: glass from wall to wall in frames of wood, a door in
    the middle, and the awning."""
    tone = (0.3, 0.42, 0.37)
    with kit.light(8.0):
        houses.wall(kit, -half, half, 0.0, high, [(-half + 0.4, 0.0, half - 0.4, 3.05)],
                    look=("plaster", "wall", (1, 1, 1)), deep=0.2)
    with kit.light(0.0):
        a, c = -half + 0.4, half - 0.4
        kit.use("timber", tone)
        for x0, y0, x1, y1 in ((a, 0.0, -0.62, 0.6), (0.62, 0.0, c, 0.6), (a, 2.9, c, 3.05), (a, 2.28, c, 2.36)):
            kit.box((x0, y0, -0.16), (x1, y1, -0.03), 0.0, 0)
        for x in (a, -2.2, -0.68, 0.6, 2.12, c - 0.08):
            kit.box((x, 0.0, -0.16), (x + 0.08, 2.95, -0.02), 0.0, 1)
        asleep, kit.asleep = kit.asleep, 0.0
        for x0, x1 in ((a, -0.6), (0.6, c)):
            b.pane(kit, x0, 0.55, x1, 2.95, -0.13)
            homes.display(kit, x0 + 0.05, x1 - 0.05, "cup")
        b.pane(kit, -0.6, 2.3, 0.6, 2.95, -0.13)
        kit.use("timber", tone)
        kit.box((-0.6, 0.05, -0.15), (0.6, 2.28, -0.09), 0.0, 1)
        b.pane(kit, -0.42, 0.95, 0.42, 2.1, -0.08)
        kit.asleep = asleep
        kit.use("timber", tone)
        kit.box((-half + 0.25, 3.12, 0.0), (half - 0.25, 3.5, 0.08), 0.012, 0)
        kit.use("plain", (0.85, 0.7, 0.36))
        for y in (3.19, 3.42):
            kit.box((-half + 0.4, y, 0.08), (half - 0.4, y + 0.018, 0.088), 0.0)
        fronts.awning(kit, -half + 0.3, half - 0.3, 3.12, 1.6, 0.62)
        for s in (-1, 1):
            with kit.at(s * (half - 0.2), 2.5, 0.02):
                b.wall_lamp(kit)


def terrace(kit):
    """The tables in front of it, for the kit at the front of the café."""
    for x, z, shade in ((-3.0, 2.9, True), (0.1, 3.3, True), (3.1, 2.9, True), (-1.6, 1.9, False), (1.7, 1.95, False)):
        with kit.at(x, p.GROUND if z > p.PAVEMENT else p.WALK, z, turn=x * 40):
            ashore.table(kit, ((1, 1, 1), "accent") if not shade else ((0.72, 0.55, 0.38), "own"),
                         (10, 135, 250) if shade else (90, 265))
        if shade:
            with kit.at(x, p.GROUND if z > p.PAVEMENT else p.WALK, z, turn=x * 25):
                parasol(kit)
    for x in (-3.9, 3.9):
        with kit.at(x, p.WALK, 0.8):
            ashore.tub(kit)


def parasol(kit):
    """A wide sunshade of cream canvas with a hem in the colour of the ground."""
    kit.density = 0.0
    kit.use("timber", (0.8, 0.66, 0.48))
    kit.tube([(0, 0.0, 0), (0, 2.72, 0)], 0.024, 6)
    for i in range(8):
        def corners(r, y):
            return [(math.sin(a) * r, y, math.cos(a) * r) for a in (i * math.pi / 4, (i + 1) * math.pi / 4)]
        for by, paint, rows in (("accent", (1, 1, 1), [(1.5, 2.02), (1.48, 2.18)]),
                                ("own", (0.95, 0.92, 0.83), [(1.48, 2.18), (0.75, 2.5), (0.0, 2.7)])):
            kit.use("canvas", paint, by)
            kit.surface([corners(r, y) for r, y in rows])
            kit.surface([corners(max(r - 0.01, 0.0), y - 0.012) for r, y in rows], flip=True)


def church(walls, kit):
    """A church behind the roofs: its nave and a tall spire of copper."""
    kit.coarse = walls.coarse = True
    with kit.light(0.8):
        for turn in (0, 90, 180, 270):
            with kit.at(0.0, 0.0, 0.0, turn=turn):
                with kit.at(0.0, 0.0, 3.1):
                    houses.wall(kit, -3.1, 3.1, 0.0, 24.0, look=STONE)
                kit.density = 0.0
                for y, high in ((11.5, 3.0), (17.6, 3.6)):
                    _far_arch(kit, -0.9, y, 1.1, high, 3.13)
                    _far_arch(kit, 0.9, y, 1.1, high, 3.13)
                kit.use("concrete", SAND)
                for y in (10.0, 16.4, 23.6):
                    kit.box((-3.35, y, 2.9), (3.35, y + 0.4, 3.4), 0.0, 0)
                for s in (-1, 1):
                    kit.box((s * 3.1 - 0.35, 0.0, 2.75), (s * 3.1 + 0.35, 24.0, 3.45), 0.0, 1)
                kit.density = 0.8
    with kit.light(0.0):
        kit.use("slates", COPPER)
        kit.turned([(3.9, 24.0), (3.3, 24.7), (2.4, 26.4), (1.2, 32.0), (0.1, 41.0)], 8, 22.5)
        kit.use("plain", (0.86, 0.7, 0.34))
        kit.turned([(0.06, 40.6), (0.34, 41.1), (0.06, 41.6), (0.04, 43.0), (0.0, 43.1)], 7)
        for x, y, w, h in ((0.0, 42.3, 1.1, 0.1),):
            kit.box((x - w / 2, y, -0.05), (x + w / 2, y + h, 0.05), 0.0, 0)
    # The nave, along x.
    with kit.at(13.5, 0.0, 0.0), kit.light(0.8):
        houses.wall(kit, -10.5, 10.5, 0.0, 10.5, look=STONE, z=5.0)
        with kit.at(0.0, 0.0, 0.0, turn=180):
            houses.wall(kit, -10.5, 10.5, 0.0, 10.5, look=STONE, z=5.0)
        with kit.at(10.5, 0.0, 0.0, turn=90):
            houses.wall(kit, -5.0, 5.0, 0.0, 10.5, gable=7.5, look=STONE)
        kit.use("slates", houses.ROOFS[3])
        for s in (-1, 1):
            kit.surface([[(-10.5, 10.3, s * 5.3), (10.8, 10.3, s * 5.3)], [(-10.5, 18.0, 0.0), (10.8, 18.0, 0.0)]],
                        flip=s < 0)
        kit.density = 0.0
        for i in range(5):
            _far_arch(kit, -8.0 + i * 4.0, 3.5, 1.5, 5.2, 5.03)
