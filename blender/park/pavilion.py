# SPDX-License-Identifier: GPL-2.0-or-later
"""What is built in the park: the bandstand, the bridge, the boat house with
its landing, the hut of the keeper and the one for cold days. Imported by
parkland.py. Each stands on the origin and faces positive z."""
import math

import numpy as np

import backs
import buildings as b
import planting
import walks as w

CREAM = (0.93, 0.91, 0.84)
BOTTLE = (0.17, 0.3, 0.25)
COPPER = (0.52, 0.8, 0.7)
OAK = (0.72, 0.55, 0.4)
EIGHTH = math.pi / 4


def _spin(r, a, y=0.0):
    return np.array((math.sin(a) * r, y, math.cos(a) * r))


# --- the bandstand -------------------------------------------------------------------------

FLOOR, EAVE = 0.86, 3.98
STEPS = 5


def bandstand(walls, kit):
    """Eight slim columns on a base of stone, railings between them, and a
    roof like a bell."""
    base, ring = 4.0, 3.62
    corners = [EIGHTH * (k + 0.5) for k in range(8)]
    with walls.light(11.0):
        for k in range(8):
            a, c = corners[k - 1], corners[k]
            turn = math.degrees((a + c) / 2) if k else 0.0
            half = base * math.sin(EIGHTH / 2)
            out = base * math.cos(EIGHTH / 2)
            with walls.at(0.0, 0.0, 0.0, turn=turn), walls.at(0.0, 0.0, out):
                walls.use("brick", (0.84, 0.58, 0.45))
                b.wall(walls, -half, half, 0.1, FLOOR - 0.1, paint=(0.86, 0.6, 0.47))
    walls.density = 0.0
    for y0, y1, r in ((-0.06, 0.16, base + 0.09), (FLOOR - 0.14, FLOOR, base + 0.11)):
        walls.use("granite", (1.0, 0.97, 0.9))
        rows = [[_spin(r, a, y) for a in corners] for y in (y0, y1 - 0.03)]
        rows.append([_spin(r - 0.03, a, y1) for a in corners])
        rows.append([_spin(base - 0.5, a, y1) for a in corners])
        walls.surface(rows, closed_u=True)
    for k, a in enumerate(corners):
        with walls.at(*_spin(base + 0.01, a), turn=math.degrees(a)):
            walls.use("granite", (1.0, 0.97, 0.9)).shade(0.05)
            walls.box((-0.2, 0.12, -0.2), (0.2, FLOOR - 0.12, 0.08), 0.015, 1)
    # The steps, towards the pond.
    front = base * math.cos(EIGHTH / 2)
    for i in range(STEPS - 1):
        y = FLOOR * (STEPS - 1 - i) / STEPS
        walls.use("granite", (1.0, 0.97, 0.9)).shade(0.06)
        walls.box((-1.05, -0.05, front + 0.06), (1.05, y, front + 0.08 + (i + 1) * 0.29), 0.015, 0)
    for s in (-1, 1):
        walls.use("granite", (0.97, 0.94, 0.87))
        walls.box((s * 1.05, -0.05, front), (s * 1.33, FLOOR - 0.16, front + 1.36), 0.02, 2)
    with kit.light(12.0):
        kit.use("deck", (1.0, 0.86, 0.68))
        floor = [_spin(base - 0.45, a, FLOOR + 0.004) for a in corners]
        lie = [(p[0], -p[2]) for p in floor]
        kit.add(floor, [list(range(8))], lie, [(u + 4, v + 4) for u, v in lie], [0], [(8, 8)])
    kit.density = 0.0
    _columns(kit, corners, ring)
    _roof_of_bells(kit, corners)
    _players(kit)


def _columns(kit, corners, ring):
    for k, a in enumerate(corners):
        foot = _spin(ring, a, FLOOR)
        with kit.at(*foot, turn=math.degrees(a)):
            kit.use("plain", BOTTLE)
            kit.turned([(0.15, 0.0), (0.15, 0.1), (0.11, 0.15), (0.1, 0.5), (0.12, 0.54), (0.07, 0.62), (0.055, 1.7),
                        (0.075, 1.74), (0.055, 1.78), (0.05, 2.56), (0.07, 2.6), (0.12, 2.76), (0.12, 2.82)], 8)
        # Lace between the columns: a bow from each side, a ring where they meet.
        b2 = corners[(k + 1) % 8]
        end = _spin(ring, b2, FLOOR)
        way = end - foot
        long = float(np.linalg.norm(way))
        with kit.at(*foot, turn=-math.degrees(math.atan2(way[2], way[0]))):
            kit.use("plain", CREAM)
            kit.box((0.05, 2.78, -0.03), (long - 0.05, 2.9, 0.03), 0.0, 0)
            kit.box((0.05, 2.34, -0.012), (long - 0.05, 2.37, 0.012), 0.0, 0)
            for i in range(8):
                x = (i + 0.5) * long / 8
                kit.tube([(x + math.sin(t) * 0.1, 2.575 + math.cos(t) * 0.19, 0.0) for t in np.linspace(0, 2 * math.pi,
                                                                                                        7)],
                         0.011, 3, caps=False)
            for s in (0, 1):
                x = lambda d: d if s == 0 else long - d
                kit.tube([(x(0.06), 1.72, 0), (x(0.16), 1.98, 0), (x(0.42), 2.22, 0), (x(0.86), 2.34, 0)], 0.018, 4)
                kit.tube([(x(0.09), 2.3, 0), (x(0.12), 2.12, 0), (x(0.24), 2.1, 0), (x(0.26), 2.22, 0),
                          (x(0.17), 2.24, 0)],
                         0.011, 3)
            if k == 7:
                # The way in, above the steps.
                continue
            kit.use("plain", CREAM)
            kit.box((0.06, 0.94, -0.035), (long - 0.06, 0.99, 0.035), 0.0, 0)
            kit.box((0.06, 0.16, -0.015), (long - 0.06, 0.19, 0.015), 0.0, 0)
            count = 14
            for i in range(count):
                x = (i + 0.5) * long / count
                kit.box((x - 0.011, 0.19, -0.011), (x + 0.011, 0.94, 0.011), 0.0, 1)
            for i in range(count // 2):
                x = (2 * i + 1) * long / count
                kit.tube([(x + math.sin(t) * 0.075, 0.78 + math.cos(t) * 0.075, 0.0)
                          for t in np.linspace(0, 2 * math.pi, 7)], 0.009, 3, caps=False)
    # Flower boxes on the railings beside the way in, and bunting lamps.
    for a in (EIGHTH, -EIGHTH, 2 * EIGHTH, -2 * EIGHTH):
        with kit.at(*_spin(ring * math.cos(EIGHTH / 2) + 0.14, a, FLOOR + 0.72), turn=math.degrees(a)):
            kit.use("plain", BOTTLE)
            kit.box((-0.75, 0.0, -0.1), (0.75, 0.2, 0.12), 0.0, 0)
            overflowing(kit, 1.5)


def overflowing(kit, wide, tones=(planting.ROSE, planting.WHITE, planting.VIOLET, planting.RED), dense=1.0):
    """What grows out of a box 0.2 m high and hangs over its front."""
    kit.use("plain")
    for i in range(round(wide * 9 * dense)):
        z = kit.between(-0.07, 0.14)
        planting.tuft(kit, (kit.between(-wide / 2, wide / 2), 0.24 - max(z, 0.0) * 0.8, z), kit.between(0.07, 0.11))
    for i in range(round(wide * 15 * dense)):
        x, z = kit.between(-wide / 2, wide / 2), kit.between(-0.08, 0.12)
        k = kit.between(0.7, 1.05)
        planting.leaf(kit, (x, 0.24, z), kit.between(-1.3, 1.3), kit.between(0.12, 0.22), 0.08, kit.between(-0.1, 0.8),
                      0.8, tuple(t * k for t in (0.25, 0.36, 0.17)), tuple(t * k for t in (0.42, 0.55, 0.26)))
    for i in range(round(wide * 17 * dense)):
        x, z = kit.between(-wide / 2, wide / 2), kit.between(-0.08, 0.22)
        tone = tones[int((x / wide + 0.5) * 5 + kit.between(0, 1.2)) % len(tones)]
        y = 0.36 - max(z, 0.0) * 1.0 + kit.between(-0.04, 0.04)
        planting.bloom(kit, (x, y, z), (kit.between(-0.5, 0.5), 0.7, 0.3 + z * 4), kit.between(0.04, 0.055), tone)


def _roof_of_bells(kit, corners):
    profile = [(4.42, EAVE - 0.14), (4.4, EAVE), (3.75, EAVE + 0.19), (2.9, EAVE + 0.5), (2.05, EAVE + 0.95),
               (1.35, EAVE + 1.5), (0.95, EAVE + 1.98)]
    for k in range(8):
        a, c = corners[k - 1], corners[k]
        with kit.light(5.0):
            kit.use("slates", COPPER, size=0.8)
            kit.surface([[_spin(r, a, y), _spin(r, c, y)] for r, y in profile[1:]])
        kit.density = 0.0
        kit.use("plain", CREAM)
        kit.tube([_spin(r, c, y + 0.02) for r, y in profile[1:]], 0.035, 4, caps=False)
        # A rim of scallops under the eave.
        kit.use("plain", CREAM)
        start, end = _spin(4.42, a, 0), _spin(4.42, c, 0)
        out = _spin(1.0, (a + c) / 2 if k else 0.0)
        for i in range(12):
            p, q = start + (end - start) * i / 12, start + (end - start) * (i + 1) / 12
            m = (p + q) / 2
            ring = [(p[0], EAVE + 0.03, p[2]), (p[0], EAVE - 0.14, p[2]),
                    (p[0] * 0.75 + q[0] * 0.25, EAVE - 0.24, p[2] * 0.75 + q[2] * 0.25), (m[0], EAVE - 0.28, m[2]),
                    (p[0] * 0.25 + q[0] * 0.75, EAVE - 0.24, p[2] * 0.25 + q[2] * 0.75), (q[0], EAVE - 0.14, q[2]),
                    (q[0], EAVE + 0.03, q[2])]
            flat = [(j * 0.1, r[1]) for j, r in enumerate(ring)]
            kit.add(ring, [list(range(7))], flat)
            kit.add([np.array(r) - out * 0.02 for r in ring], [list(range(6, -1, -1))], flat[::-1])
    # The ceiling, a ring beam, and a little lantern on top.
    kit.use("timber", (0.86, 0.8, 0.68))
    kit.surface([[_spin(0.0, a, EAVE + 0.55) for a in corners], [_spin(4.36, a, EAVE - 0.02) for a in corners]],
                closed_u=True, flip=False)
    kit.use("plain", CREAM)
    kit.surface([[_spin(r, a, y) for a in corners] for r, y in ((1.02, EAVE + 1.95), (1.05, EAVE + 2.05),
                                                                (0.85, EAVE + 2.08))], closed_u=True)
    for a in corners:
        kit.beam(_spin(0.72, a, EAVE + 2.05), _spin(0.72, a, EAVE + 2.5), 0.05, 0.05, 0.0)
    kit.use("plain", (0.5, 0.3, 0.4), "lit")
    kit.surface([[_spin(0.66, a, EAVE + y) for a in corners] for y in (2.05, 2.5)], closed_u=True)
    kit.use("slates", COPPER, size=0.8)
    kit.surface([[_spin(r, a, EAVE + y) for a in corners] for r, y in ((0.98, 2.46), (0.6, 2.68), (0.25, 3.02),
                                                                       (0.05, 3.3))], closed_u=True)
    kit.use("iron", (0.86, 0.66, 0.3))
    kit.turned([(0.04, EAVE + 3.26), (0.09, EAVE + 3.38), (0.03, EAVE + 3.46), (0.055, EAVE + 3.54),
                (0.0, EAVE + 3.95)], 7)
    # Bulbs along the eave and a lamp in the middle.
    for k in range(8):
        a, c = corners[k - 1], corners[k]
        start, end = _spin(4.1, a, EAVE - 0.2), _spin(4.1, c, EAVE - 0.2)
        for i in range(5):
            at = start + (end - start) * (i + 0.5) / 5
            kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
            with kit.at(at[0], at[1] - 0.1, at[2]):
                kit.turned([(0.0, -0.05), (0.045, 0.0), (0.0, 0.07)], 5)
    with kit.at(0.0, EAVE - 0.5, 0.0):
        kit.use("plain", CREAM)
        kit.tube([(0, 0.25, 0), (0, 1.0, 0)], 0.015, 3)
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        kit.turned([(0.0, -0.2), (0.16, -0.1), (0.2, 0.06), (0.1, 0.22), (0.0, 0.25)], 8)


def _players(kit):
    """What the band left for the evening: chairs, stands for the music, a
    drum."""
    for x, z, turn in ((-1.5, -0.4, 30), (-0.55, -1.2, 10), (0.6, -1.25, -10), (1.55, -0.5, -32)):
        with kit.at(x, FLOOR, z, turn=turn):
            stool(kit)
            with kit.at(0.0, 0.0, 0.75):
                kit.use("iron", (0.3, 0.32, 0.32))
                kit.tube([(0, 0, 0), (0, 1.02, 0)], 0.013, 4)
                for t in range(3):
                    kit.tube([(0, 0.18, 0), (math.sin(t * 2.1) * 0.22, 0.0, math.cos(t * 2.1) * 0.22)], 0.01, 3)
                with kit.at(0.0, 1.08, 0.0, tilt=24):
                    kit.box((-0.22, -0.13, -0.01), (0.22, 0.15, 0.01), 0.0)
                    kit.use("plain", (0.96, 0.95, 0.9))
                    for s in (-1, 1):
                        kit.box((s * 0.01, -0.1, -0.024), (s * 0.2, 0.13, -0.012), 0.0)
    with kit.at(0.1, FLOOR + 0.42, -2.2, turn=8, tilt=90):
        kit.use("plain", (0.72, 0.24, 0.2))
        kit.turned([(0.4, -0.2), (0.4, 0.2)], 16)
        kit.use("plain", (0.95, 0.93, 0.86))
        kit.turned([(0.41, 0.17), (0.41, 0.22), (0.37, 0.22), (0.0, 0.2)], 16)
        kit.turned([(0.41, -0.22), (0.41, -0.17)], 16)


def stool(kit):
    kit.use("timber", OAK)
    kit.box((-0.2, 0.42, -0.2), (0.2, 0.46, 0.2), 0.01, 0)
    for x in (-0.17, 0.17):
        for z in (-0.17, 0.17):
            kit.box((x - 0.018, 0.0, z - 0.018), (x + 0.018, 0.42 if z > 0 else 0.9, z + 0.018), 0.0, 1)
    for y in (0.62, 0.78):
        kit.box((-0.18, y, -0.185), (0.18, y + 0.08, -0.165), 0.0, 0)


# --- the bridge --------------------------------------------------------------------------------

RISE = 0.82


def _bow(x):
    """How high the deck of the bridge is over its feet."""
    return RISE * max(0.0, 1.0 - (x / (w.SPAN + 1.5)) ** 2) ** 1.15


def bridge(walls, kit):
    """A low bow of white timber on two feet of stone. It runs along x."""
    half, wide = w.SPAN + 1.5, 1.0
    xs = np.linspace(-half, half, 19)
    walls.density = 0.0
    for s in (-1, 1):
        for z in (-1, 1):
            walls.use("granite", (1.0, 0.97, 0.9)).shade(0.05)
            walls.box((s * (half - 1.5), w.WATER - 0.1, z * (wide - 0.1)), (s * (half + 0.15), _bow(half - 1.3) - 0.16,
                                                                            z * (wide + 0.24)), 0.03, 0)
        walls.use("granite", (0.92, 0.9, 0.84))
        walls.box((s * (half - 1.45), w.WATER - 0.1, -wide), (s * (half - 1.15), _bow(half - 1.3) - 0.14, wide), 0.02,
                  2)
    kit.density = 0.0
    # Two bows under the deck, then its boards.
    for z in (-0.8, 0.8):
        kit.use("plain", CREAM)
        low = [(x, _bow(x) - 0.3 - 0.1 * (1 - (x / half) ** 2), z) for x in xs]
        for p, q in zip(low, low[1:]):
            kit.beam(p, q, 0.12, 0.26, 0.0)
    count = 52
    for i in range(count):
        x = -half + (i + 0.5) * 2 * half / count
        slope = math.degrees(math.atan2(_bow(x + 0.05) - _bow(x - 0.05), 0.1))
        kit.use("timber", OAK).shade(0.12)
        with kit.at(x, _bow(x), 0.0, roll=slope):
            kit.box((-half / count + 0.004, -0.05, -wide), (half / count - 0.004, 0.0, wide), 0.0, 2)
    for z in (-wide + 0.06, wide - 0.06):
        kit.use("plain", CREAM)
        posts = np.linspace(-half, half, 9)
        for x in posts:
            kit.box((x - 0.045, _bow(x) - 0.1, z - 0.045), (x + 0.045, _bow(x) + 0.98, z + 0.045), 0.01, 1)
            with kit.at(x, _bow(x) + 0.98, z):
                kit.turned([(0.065, 0.0), (0.06, 0.03), (0.0, 0.1)], 6)
        for up, r in ((0.9, 0.032), (0.14, 0.022)):
            kit.tube([(x, _bow(x) + up, z) for x in xs], r, 5)
        # Crosses between the posts.
        for a, c in zip(posts, posts[1:]):
            for lo, hi in ((0.16, 0.88), (0.88, 0.16)):
                kit.beam((a + 0.04, _bow(a) + lo, z), (c - 0.04, _bow(c) + hi, z), 0.03, 0.045, 0.0)


# --- the boat house ------------------------------------------------------------------------------

def lapped(kit, x0, x1, y0, y1, holes=(), gable=0.0, by="first", paint=(1, 1, 1), board=0.19):
    """A wall of painted boards, each lapping over the one below it, around
    openings (x0, y0, x1, y1) and up into a gable. They share one chart of the
    light map: a board of its own would be two pixels high there."""
    count = round((y1 - y0 + gable) / board)
    step = (y1 - y0 + gable) / count
    points, faces, uv, light, tones = [], [], [], [], []
    for i in range(count):
        low, top = y0 + i * step, y0 + (i + 1) * step
        m = (low + top) / 2

        def inset(y):
            return max(0.0, (y - y1) / gable * (x1 - x0) / 2) if gable else 0.0

        runs = [(x0, x1)]
        for h in holes:
            if h[1] < m < h[3]:
                runs = [(x0, h[0]), (h[2], x1)]
        for a, c in runs:
            la, lc = max(a, x0 + inset(low)), min(c, x1 - inset(low))
            ta, tc = max(a, x0 + inset(top)), min(c, x1 - inset(top))
            if lc - la < 0.05:
                continue
            tc = max(tc, ta)
            ring = [(la, low, 0.026), (lc, low, 0.026), (tc, top, 0.0), (ta, top, 0.0)]
            ring = ring if tc - ta > 0.02 else ring[:3]
            faces.append(list(range(len(points), len(points) + len(ring))))
            points += ring
            uv += [(x + i * 0.7, y) for x, y, _ in ring]
            light += [(x - x0, y - y0) for x, y, _ in ring]
            tones.append(math.sqrt(kit.between(0.95, 1.05)))
            if i:
                # The line of shade it throws on the one below.
                faces.append(list(range(len(points), len(points) + 4)))
                points += [(la, low - 0.022, 0.007), (lc, low - 0.022, 0.007), (lc, low + 0.002, 0.007),
                           (la, low + 0.002, 0.007)]
                uv += [(0.0, 0.0)] * 4
                light += [(x - x0, low - y0 + 0.5 * step) for x in (la, lc, lc, la)]
                tones.append(math.sqrt(0.42))
    kit.use("plain", paint, by)
    kit.add(points, faces, uv, light, [0] * len(faces), [(x1 - x0, y1 - y0 + gable)])
    # Each was painted on another day.
    kit._look[-1][:, :3] = np.minimum(kit._look[-1][:, :3] * np.array(tones)[:, None], 1.0)


def boathouse(kit, flag=True):
    """Boards on piles over the water under a steep roof, an open gate to row
    in by, and a little gallery over it. Its front stands in the water."""
    wide, deep, eave, ridge = 4.6, 5.6, 2.75, 4.75
    half = wide / 2
    low = w.WATER - 0.1
    with kit.light(20.0):
        holes = [(-1.25, low, 1.25, 1.85), (-0.5, 2.5, 0.5, 3.35)]
        lapped(kit, -half, half, low, eave, [holes[0]], ridge - eave)
        for s, turn in ((1, 90), (-1, -90)):
            with kit.at(s * half, 0.0, -deep / 2, turn=turn):
                lapped(kit, -deep / 2, deep / 2, low, eave, [(-0.5, 0.95, 0.5, 1.95)])
        with kit.at(0.0, 0.0, -deep, turn=180):
            lapped(kit, -half, half, 0.0, eave, (), ridge - eave)
    for s, turn in ((1, 90), (-1, -90)):
        with kit.at(s * half, 0.0, -deep / 2, turn=turn):
            b.window(kit, 0.0, 0.95, 1.0, 1.0, z=-0.07, across=2, up=2, paint=CREAM, stone=False, sharp=True)
            _trim(kit, -0.5, 0.95, 0.5, 1.95)
    # Inside it is dark over the water.
    kit.density = 0.0
    kit.use("timber", (0.34, 0.28, 0.23))
    kit.surface([[(-1.9, low, -0.13), (-1.9, low, -4.6), (1.9, low, -4.6), (1.9, low, -0.13)],
                 [(-1.9, 2.3, -0.13), (-1.9, 2.3, -4.6), (1.9, 2.3, -4.6), (1.9, 2.3, -0.13)]])
    kit.surface([[(-1.9, 2.3, -4.6), (1.9, 2.3, -4.6)], [(-1.9, 2.3, -0.13), (1.9, 2.3, -0.13)]])
    for s in (-1, 1):
        kit.use("plain", CREAM)
        kit.box((s * 1.25, low, -0.02), (s * 1.41, 1.95, 0.06), 0.012, 1)
        kit.box((s * (half - 0.02) - 0.08, low, -0.04), (s * (half - 0.02) + 0.08, eave, 0.05), 0.012, 1)
        # The leaves of the gate, folded open.
        with kit.at(s * 1.41, 0.0, 0.05, turn=s * 62):
            for i in range(6):
                a = s * (i * 0.2 + 0.1)
                kit.use("plain", CREAM).shade(0.05)
                kit.box((a - 0.095, -0.28, -0.02), (a + 0.095, 1.8 - 0.05 * i, 0.02), 0.0, 1)
            kit.use("plain", BOTTLE)
            kit.box((0.0, 0.0, 0.02), (s * 1.2, 0.1, 0.05), 0.0, 0)
            kit.box((0.0, 1.35, 0.02), (s * 1.2, 1.45, 0.05), 0.0, 0)
    bow = [(-1.41 + 2.82 * t, 1.85 + 0.28 * math.sin(math.pi * t), 0.03) for t in np.linspace(0, 1, 9)]
    for p, q in zip(bow, bow[1:]):
        kit.use("plain", CREAM)
        kit.beam(p, q, 0.08, 0.16, 0.0)
    # The gallery with its door.
    kit.use("timber", OAK)
    kit.box((-1.3, 2.3, 0.0), (1.3, 2.38, 0.72), 0.0, 0)
    for s in (-1, 1):
        kit.use("plain", CREAM)
        kit.beam((s * 1.1, 1.85, 0.02), (s * 1.1, 2.3, 0.6), 0.07, 0.07, 0.0)
        kit.box((s * 1.25 - 0.035, 2.38, 0.64), (s * 1.25 + 0.035, 3.1, 0.71), 0.0, 1)
        kit.box((s * 1.25 - 0.025, 3.02, 0.0), (s * 1.25 + 0.025, 3.08, 0.7), 0.0, 2)
    kit.box((-1.28, 3.04, 0.64), (1.28, 3.1, 0.71), 0.0, 0)
    for i in range(15):
        x = -1.16 + i * 2.32 / 14
        kit.box((x - 0.045, 2.42, 0.66), (x + 0.045, 2.98, 0.685), 0.0, 1)
    b.pane(kit, -0.42, 2.42, 0.42, 3.52, 0.015)
    kit.use("plain", CREAM)
    for box in ((-0.5, 2.38, -0.42, 3.6), (0.42, 2.38, 0.5, 3.6), (-0.5, 3.52, 0.5, 3.62), (-0.025, 2.4, 0.025, 3.55),
                (-0.45, 2.95, 0.45, 3.0)):
        kit.box((box[0], box[1], 0.01), (box[2], box[3], 0.05), 0.0)
    _pitched(kit, half, eave, ridge, 0.0, -deep, "slates", (0.92, 0.64, 0.5), 0.42)
    # Oars crossed in the gable, and a flag.
    for s in (-1, 1):
        with kit.at(0.0, 3.98, 0.05, roll=s * 52):
            kit.use("timber", (0.95, 0.8, 0.6))
            kit.box((-0.02, -0.62, s * 0.008), (0.02, 0.4, 0.025 + s * 0.008), 0.0, 1)
            kit.use("plain", (1, 1, 1), "accent")
            kit.box((-0.065, 0.3, s * 0.008), (0.065, 0.66, 0.02 + s * 0.008), 0.0, 1)
    if flag:
        kit.use("plain", CREAM)
        kit.tube([(0, ridge - 0.1, 0.3), (0, ridge + 1.7, 0.3)], [0.03, 0.018], 5)
        rows = [[(0.02 + u * 0.95, ridge + y - 0.1 * u + 0.05 * math.sin(u * 5), 0.3 + 0.1 * math.sin(u * 6.5))
                 for u in np.linspace(0, 1, 7)] for y in (1.1, 1.66)]
        for band in range(3):
            lo, hi = [np.array(rows[0]) + (np.array(rows[1]) - np.array(rows[0])) * t for t in (band / 3,
                                                                                                (band + 1) / 3)]
            kit.use("canvas", (1, 1, 1) if band != 1 else CREAM, "accent" if band != 1 else "own")
            kit.surface([lo, hi])
            kit.surface([lo, hi], flip=True)


def _trim(kit, x0, y0, x1, y1, z=0.0, paint=CREAM, wide=0.1):
    kit.use("timber", paint)
    for box in ((x0 - wide, y0 - wide, x0, y1 + wide), (x1, y0 - wide, x1 + wide, y1 + wide), (x0, y1, x1, y1 + wide),
                (x0 - 0.05, y0 - wide, x1 + 0.05, y0)):
        kit.box((box[0], box[1], z - 0.02), (box[2], box[3], z + 0.045), 0.0)


def _pitched(kit, half, eave, ridge, front, back, layer, paint, over=0.35, by="own", density=8.0):
    """A steep roof with its ridge along z, curving out a little at the eaves."""
    rise = (ridge - eave) / half
    for s in (-1, 1):
        line = [(half + over, eave - rise * over * 0.55), (half, eave + 0.02), (half * 0.5, (eave + ridge) / 2),
                (0.0, ridge)]
        with kit.light(density):
            kit.use(layer, paint, by)
            kit.surface([[(s * x, y, front + over), (s * x, y, back - over)] for x, y in line], flip=s < 0)
        kit.density = 0.0
        kit.use("timber", (0.6, 0.5, 0.4))
        kit.surface([[(s * x, y - 0.05, front + over), (s * x, y - 0.05, back - over)] for x, y in line], flip=s > 0)
        for z in (front + over, back - over):
            kit.use("plain", CREAM)
            for p, q in zip(line, line[1:]):
                kit.beam((s * p[0], p[1] - 0.06, z), (s * q[0], q[1] - 0.06, z), 0.05, 0.17, 0.0)
        kit.box((s * (half + over) - 0.02, line[0][1] - 0.07, back - over),
                (s * (half + over) + 0.02, line[0][1] - 0.005,
                                                                            front + over), 0.0, 2)
    kit.use(layer, tuple(t * 0.85 for t in paint), by)
    kit.tube([(0.0, ridge + 0.01, front + over), (0.0, ridge + 0.01, back - over)], 0.085, 5)


def landing(kit):
    """Boards on piles beside the boat house, with a lamp post's worth of
    rope, a rack of oars and a life ring. Runs along z from w.LANDING."""
    x, z0, z1 = w.LANDING
    kit.density = 0.0
    top = 0.08
    count = round((z1 - z0) / 0.17)
    for i in range(count):
        z = z0 + (i + 0.5) * (z1 - z0) / count
        kit.use("timber", (0.78, 0.66, 0.52)).shade(0.13)
        kit.box((x - 0.72 + kit.between(-0.02, 0.02), top - 0.05, z - 0.078),
                (x + 0.72 + kit.between(-0.02, 0.02), top, z + 0.078),
                0.0, 0)
    kit.use("timber", (0.5, 0.42, 0.34))
    for s in (-1, 1):
        kit.box((x + s * 0.55 - 0.05, top - 0.2, z0), (x + s * 0.55 + 0.05, top - 0.05, z1), 0.0, 2)
        for z in np.linspace(z0 + 0.6, z1 - 0.15, 4):
            kit.use("timber", (0.55, 0.46, 0.36)).shade(0.1)
            high = 0.62 if z > z1 - 1.0 or s > 0 else top
            kit.tube([(x + s * 0.72, w.WATER - 0.15, z), (x + s * 0.72, high, z)], 0.075, 7)
    for s in (-1, 1):
        kit.rope([(x + s * 0.72, 0.5, z1 - 0.15), (x + s * 0.74, 0.3, z1 - 0.5)], 0.014)
    import quay
    for z_a, z_b in zip(np.linspace(z0 + 0.6, z1 - 0.15, 4), np.linspace(z0 + 0.6, z1 - 0.15, 4)[1:]):
        kit.rope(quay.hang((x + 0.72, 0.55, z_a), (x + 0.72, 0.55, z_b), 0.12, 7), 0.014)


# --- huts --------------------------------------------------------------------------------------------

def keepers_hut(walls, kit):
    """A cottage no larger than a room: oak and plaster over brick, a steep
    roof, roses at the door."""
    wide, deep, eave, ridge = 4.4, 3.8, 2.35, 4.35
    half = wide / 2
    with walls.light(8.0):
        b.wall(walls, -half, half, -0.1, 0.75, [(0.45, 0.0, 1.35, 0.75)], paint=b.BRICK[2], deep=0.1)
        for s, turn in ((1, 90), (-1, -90)):
            with walls.at(s * half, 0.0, -deep / 2, turn=turn):
                b.wall(walls, -deep / 2, deep / 2, -0.1, 0.75, paint=b.BRICK[2])
    with kit.light(11.0):
        b.wall(kit, -half, half, 0.75, eave, [(0.45, 0.75, 1.35, 2.05), (-1.45, 1.0, -0.35, 2.0)], layer="plaster",
               paint=(0.96, 0.93, 0.84), gable=ridge - eave, deep=0.1)
        for s, turn in ((1, 90), (-1, -90)):
            with kit.at(s * half, 0.0, -deep / 2, turn=turn):
                b.wall(kit, -deep / 2, deep / 2, 0.75, eave, [(-0.45, 1.05, 0.45, 1.95)], layer="plaster",
                       paint=(0.96, 0.93, 0.84), deep=0.1)
                b.window(kit, 0.0, 1.05, 0.9, 0.9, z=-0.06, across=2, up=2, paint=CREAM, stone=False, sharp=True)
    oak = (0.42, 0.31, 0.23)
    kit.use("timber", oak)
    for x in (-half + 0.06, half - 0.06, -1.62, -0.2, 0.34, 1.46):
        kit.box((x - 0.06, 0.75, -0.01), (x + 0.06, eave, 0.03), 0.0, 1)
    for y in (0.78, eave - 0.02):
        kit.box((-half, y - 0.07, -0.01), (half, y + 0.07, 0.035), 0.0, 0)
    for s in (-1, 1):
        kit.beam((s * (half - 0.7), eave, 0.012), (s * 0.5, eave + 1.2, 0.012), 0.03, 0.11, 0.0)
    kit.box((-0.05, eave, -0.01), (0.05, ridge - 0.25, 0.03), 0.0, 1)
    kit.box((-1.0, eave + 0.85, -0.01), (1.0, eave + 0.95, 0.03), 0.0, 0)
    b.window(kit, -0.9, 1.0, 1.1, 1.0, z=-0.07, across=3, up=2, paint=CREAM, stone=False, sharp=True)
    for s in (-1, 1):
        x = -0.9 + s * 0.83
        kit.use("timber", (1, 1, 1), "accent")
        kit.box((x - 0.25, 0.98, 0.02), (x + 0.25, 2.02, 0.06), 0.0, 1)
        kit.use("plain", CREAM)
        kit.box((x - 0.07, 1.62, 0.06), (x + 0.07, 1.76, 0.07), 0.0)
    with kit.at(-0.9, 0.78, 0.13):
        kit.use("timber", oak)
        kit.box((-0.6, 0.0, -0.1), (0.6, 0.2, 0.12), 0.0, 0)
        overflowing(kit, 1.2, (planting.RED, planting.WHITE, planting.RED, planting.ROSE))
    # A door in two halves, the upper one open.
    b.dark(kit, 0.45, 0.0, 1.35, 2.05, -0.09)
    for i in range(6):
        kit.use("timber", (1, 1, 1), "accent").shade(0.08)
        kit.box((0.46 + i * 0.148, 0.05, -0.08), (0.46 + (i + 1) * 0.148 - 0.006, 1.02, -0.045), 0.0, 1)
    with kit.at(1.35, 0.0, -0.04, turn=-118):
        for i in range(6):
            kit.use("timber", (1, 1, 1), "accent").shade(0.08)
            kit.box((-0.89 + i * 0.148, 1.05, -0.02), (-0.89 + (i + 1) * 0.148 - 0.006, 2.02, 0.015), 0.0, 1)
    walls.density = 0.0
    walls.use("granite", (1.0, 0.97, 0.9))
    walls.box((0.25, -0.1, -0.1), (1.55, 0.07, 0.6), 0.02, 0)
    _pitched(kit, half, eave, ridge, 0.0, -deep, "slates", (0.98, 0.62, 0.47), 0.4)
    backs.chimney(walls, kit, -0.9, -deep * 0.7, ridge + 0.55, 0.7, 1)
    kit.density = 0.0
    planting.climbing(kit, [(1.66, 0.0, 0.1), (1.72, 1.0, 0.12), (1.5, 2.05, 0.14), (0.7, 2.5, 0.16),
                            (-0.3, 2.62, 0.15)],
                      (planting.ROSE, planting.WHITE, planting.ROSE), dense=20, wide=0.2)


def water_butt(kit):
    """A barrel under a pipe."""
    import cargo
    cargo.barrel(kit)


def warming_hut(kit):
    """For cold days: a hut of logs with a stove, a window that glows, a bench
    along its front under the eaves."""
    wide, deep, eave, ridge = 4.2, 3.2, 2.2, 3.7
    half = wide / 2
    kit.density = 0.0
    r = 0.13
    log = (0.74, 0.52, 0.36)
    count = round(eave / (2 * r * 0.94))
    step = eave / count
    door, glass = (-0.45, 0.45), (0.85, 1.65)
    for i in range(count):
        y = (i + 0.5) * step
        runs = [(-half - 0.2, half + 0.2)]
        if y < 1.95:
            runs = [(-half - 0.2, door[0]), (door[1], half + 0.2)]
            if 0.9 < y < 1.75:
                runs = [(-half - 0.2, -1.65), (-0.85, door[0]), (door[1], glass[0]), (glass[1], half + 0.2)]
        for a, c in runs:
            kit.use("timber", log).shade(0.12)
            kit.tube([(a, y, 0.0), (c, y, 0.0)], r, 7)
        for s in (-1, 1):
            kit.use("timber", log).shade(0.12)
            kit.tube([(s * half, y + step / 2, 0.2), (s * half, y + step / 2, -deep - 0.2)], r, 7)
        kit.use("timber", log).shade(0.12)
        kit.tube([(-half - 0.2, y, -deep), (half + 0.2, y, -deep)], r, 5)
    for s in (0, 1):
        z = 0.02 if s == 0 else -deep - 0.02
        kit.use("timber", (0.66, 0.47, 0.34))
        ring = [(-half, eave, z), (half, eave, z), (0.0, ridge, z)]
        kit.add(ring if s == 0 else ring[::-1], [[0, 1, 2]], [(p[1], p[0]) for p in (ring if s == 0 else ring[::-1])])
    for a, c in (glass, (-1.65, -0.85)):
        b.pane(kit, a, 0.88, c, 1.8, -0.02)
        _trim(kit, a, 0.9, c, 1.75, 0.13, CREAM, 0.08)
        kit.use("plain", CREAM)
        kit.box(((a + c) / 2 - 0.02, 0.9, 0.09), ((a + c) / 2 + 0.02, 1.75, 0.13), 0.0)
        kit.box((a, 1.3, 0.09), (c, 1.34, 0.13), 0.0)
    for i in range(6):
        kit.use("timber", (1, 1, 1), "accent").shade(0.08)
        kit.box((door[0] + i * 0.15, 0.04, 0.02), (door[0] + (i + 1) * 0.15 - 0.006, 1.92, 0.06), 0.0, 1)
    _trim(kit, door[0], 0.06, door[1], 1.9, 0.13, CREAM, 0.08)
    _pitched(kit, half, eave, ridge, 0.0, -deep, "slates", (0.72, 0.74, 0.74), 0.5, density=0.0)
    # The pipe of the stove.
    kit.use("steel", (0.34, 0.36, 0.37))
    kit.tube([(1.0, eave + 0.6, -2.2), (1.0, ridge + 0.75, -2.2)], 0.09, 8)
    with kit.at(1.0, ridge + 0.85, -2.2):
        kit.turned([(0.17, 0.0), (0.0, 0.14)], 8)
    kit.use("timber", OAK)
    for a, c in ((-half + 0.1, -0.6), (0.6, half - 0.1)):
        kit.box((a, 0.42, 0.18), (c, 0.47, 0.55), 0.01, 0)
        for x in (a + 0.12, c - 0.12):
            kit.box((x - 0.05, 0.0, 0.22), (x + 0.05, 0.42, 0.5), 0.0, 1)
    with kit.at(0.72, 1.98, 0.14):
        b.wall_lamp(kit)


def logs(kit, wide=2.4, rows=6, r=0.12, long=0.9):
    """Firewood stacked between two stakes under a little roof."""
    kit.density = 0.0
    for i in range(rows):
        count = int(wide / (2 * r)) - i % 2
        for j in range(count):
            x = -wide / 2 + r + (2 * j + i % 2) * r
            size = r * kit.between(0.84, 1.0)
            kit.use("bark", (0.95, 0.85, 0.75)).shade(0.2)
            kit.tube([(x, r + i * r * 1.75, -long), (x, r + i * r * 1.75, 0.0)], size, 7, caps=False)
            kit.use("timber", (0.95, 0.78, 0.56)).shade(0.15)
            with kit.at(x, r + i * r * 1.75, kit.between(-0.03, 0.03), tilt=90):
                kit.disc(size, 0.0, 7)
    high = rows * r * 1.75 + 0.3
    kit.use("timber", OAK)
    for x in (-wide / 2 - 0.06, wide / 2 + 0.06):
        for z in (-long + 0.1, -0.1):
            kit.box((x - 0.045, -0.1, z - 0.045), (x + 0.045, high + (0.16 if z > -0.2 else 0.0), z + 0.045), 0.0, 1)
    kit.use("slates", (0.72, 0.74, 0.74))
    kit.surface([[(-wide / 2 - 0.25, high + 0.2, 0.2), (wide / 2 + 0.25, high + 0.2, 0.2)],
                 [(-wide / 2 - 0.25, high - 0.02, -long - 0.15), (wide / 2 + 0.25, high - 0.02, -long - 0.15)]])
    kit.use("timber", OAK)
    kit.box((-wide / 2 - 0.25, high + 0.1, 0.17), (wide / 2 + 0.25, high + 0.2, 0.2), 0.0, 0)
