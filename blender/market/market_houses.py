# SPDX-License-Identifier: GPL-2.0-or-later
"""The houses around the market: tall fronts of warm plaster or of oak and
plaster, over arcades of pale stone, with gables, oriels, shutters and signs
of iron. Imported by market_gathered.py.

A house is written into two kits at once, `walls` for brick and `kit` for
everything else. It stands with the middle of its front on the origin and
faces positive z.
"""
import math

import numpy as np

import backs
import buildings as b
import fronts
import homes
import market_plan as p
import market_signs as signs

SAND = (0.93, 0.85, 0.71)
WHITE = (0.93, 0.9, 0.83)
OAK = [(0.37, 0.27, 0.2), (0.47, 0.3, 0.22), (0.33, 0.29, 0.25)]
ROOFS = [(1.0, 0.6, 0.45), (0.94, 0.53, 0.41), (1.0, 0.68, 0.53), (0.9, 0.56, 0.46)]
DOORS = [(0.3, 0.42, 0.36), (0.5, 0.27, 0.2), (0.27, 0.36, 0.46), (0.55, 0.41, 0.27)]


def _flat(kit, x0, y0, x1, y1, z):
    kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
            [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


def wall(kit, x0, x1, y0, y1, holes=(), deep=0.16, gable=0.0, look=("plaster", "own", (1, 1, 1)), z=0.0):
    """A wall that faces positive z, with openings (x0, y0, x1, y1). What one
    sees of its thickness in them carries light in its corners."""
    layer, by, paint = look
    kit.use(layer, paint, by)
    xs = sorted({x0, x1, *[h[0] for h in holes], *[h[2] for h in holes]})
    ys = sorted({y0, y1, *[h[1] for h in holes], *[h[3] for h in holes]})
    points, faces, uv, light = [], [], [], []

    def face(ring):
        faces.append(list(range(len(points), len(points) + len(ring))))
        points.extend((x, y, z) for x, y in ring)
        uv.extend(ring)
        light.extend((x - x0, y - y0) for x, y in ring)

    for a, c in zip(xs, xs[1:]):
        # Strips as high as they can be, so that there are few of them.
        run = None
        for e, f in zip(ys, ys[1:]):
            mx, my = (a + c) / 2, (e + f) / 2
            free = not any(h[0] < mx < h[2] and h[1] < my < h[3] for h in holes)
            if free:
                run = (run[0], f) if run else (e, f)
            if run and (not free or f == ys[-1]):
                face([(a, run[0]), (c, run[0]), (c, run[1]), (a, run[1])])
                run = None
    if gable > 0.0:
        face([(x0, y1), (x1, y1), ((x0 + x1) / 2, y1 + gable)])
    kit.add(points, faces, uv, light, [0] * len(faces), [(x1 - x0, y1 - y0 + gable)])
    if deep <= 0.0:
        return
    with kit.light(0.0):
        for a, e, c, f in holes:
            for q, r in (((c, f), (a, f)), ((a, e), (c, e)), ((c, e), (c, f)), ((a, f), (a, e))):
                long = abs(r[0] - q[0]) + abs(r[1] - q[1])
                kit.add([(*q, z), (*r, z), (*r, z - deep), (*q, z - deep)], [[0, 1, 2, 3]],
                        [(0, 0), (long, 0), (long, deep), (0, deep)])


# --- the arcade ------------------------------------------------------------------------------

def arcade(kit, half, high, count, look, near=True, pier=0.6, thick=0.5, flat_top=0.0):
    """A wall on arches: `count` of them over the width, `high` metres up."""
    layer, by, paint = look
    bay = 2 * half / count
    w = (bay - pier) / 2
    rise = min(w, 1.0)
    spring = high - 0.62 - rise
    steps = 10 if near else 6
    kit.use(layer, paint, by)
    points, faces, uv, light = [], [], [], []

    def face(ring):
        faces.append(list(range(len(points), len(points) + len(ring))))
        points.extend((x, y, 0.0) for x, y in ring)
        uv.extend(ring)
        light.extend((x + half, y) for x, y in ring)

    arches = []
    for i in range(count):
        c = -half + (i + 0.5) * bay
        arch = [(c - w * math.cos(t), spring + rise * math.sin(t)) for t in np.linspace(0, math.pi, steps + 1)]
        arches.append((c, arch))
        face([(c - bay / 2, 0), (c - w, 0), (c - w, high), (c - bay / 2, high)])
        face([(c + w, 0), (c + bay / 2, 0), (c + bay / 2, high), (c + w, high)])
        for q, r in zip(arch, arch[1:]):
            face([q, r, (r[0], high), (q[0], high)])
    kit.add(points, faces, uv, light, [0] * len(faces), [(2 * half, high)])
    with kit.light(0.0):
        for c, arch in arches:
            path = [(c - w, 0.0), *arch, (c + w, 0.0)]
            run = 0.0
            for q, r in zip(path, path[1:]):
                long = math.hypot(r[0] - q[0], r[1] - q[1])
                kit.add([(*r, 0.0), (*q, 0.0), (*q, -thick), (*r, -thick)], [[0, 1, 2, 3]],
                        [(0, run + long), (0, run), (thick, run), (thick, run + long)])
                run += long
        if near:
            kit.use("concrete", tuple(min(1.0, k * 1.04) for k in SAND))
            for i in range(count + 1):
                x = -half + i * bay
                a, c = max(x - pier / 2, -half), min(x + pier / 2, half)
                kit.box((a - 0.05 * (i > 0), 0.0, -0.1), (c + 0.05 * (i < count), 0.42, 0.06), 0.02, 0)
                kit.box((a - 0.06 * (i > 0), spring - 0.14, -thick), (c + 0.06 * (i < count), spring, 0.07), 0.015, 0)
            for c, arch in arches:
                # Dressed stones around the arch, the middle one larger.
                inner = np.array(arch)
                mid = np.array([c, spring])
                for k in range(len(arch) - 1):
                    q, r = inner[k], inner[k + 1]
                    key = k in (steps // 2 - 1, steps // 2) and steps % 2 == 0
                    out = 0.34 if not key else 0.4
                    u, v = q + (q - mid) / np.linalg.norm(q - mid) * out, r + (r - mid) / np.linalg.norm(r - mid) * out
                    kit.use("concrete", SAND).shade(0.07)
                    z = 0.035 if not key else 0.06
                    ring = [(*q, z), (*r, z), (*v, z), (*u, z)]
                    kit.add(ring, [[0, 1, 2, 3]], [(t[0], t[1]) for t in ring])
                    kit.add([(*u, z), (*v, z), (*v, 0.0), (*u, 0.0)], [[0, 1, 2, 3]],
                            [(0, 0), (0.3, 0), (0.3, z), (0, z)])


def _under(kit, half, high, deep, near, what, seed, count):
    """What one sees through the arches: a ceiling of beams, the front of a
    shop with its light, a door."""
    rng = np.random.default_rng(seed + 50)
    tone = DOORS[seed % 4]
    with kit.light(0.0):
        kit.use("plaster", (0.62, 0.52, 0.42))
        kit.add([(-half, high - 0.03, -deep), (half, high - 0.03, -deep), (half, high - 0.03, 0.0),
                 (-half, high - 0.03, 0.0)], [[0, 1, 2, 3]], [(-half, 0), (half, 0), (half, deep), (-half, deep)])
        if near:
            kit.use("timber", (0.42, 0.32, 0.24))
            for i in range(round(half * 2 / 0.9)):
                x = -half + 0.45 + i * 0.9
                kit.box((x - 0.07, high - 0.2, -deep), (x + 0.07, high - 0.03, -0.5), 0.0, 2)
    with kit.at(0.0, 0.0, -deep), kit.light(0.0):
        bay = 2 * half / count
        door = int(rng.integers(0, count))
        kit.use("plaster", (0.84, 0.75, 0.6))
        _flat(kit, -half, 0.0, half, high, -0.14)
        for i in range(count):
            a, c = -half + i * bay + 0.28, -half + (i + 1) * bay - 0.28
            kit.use("timber", tone)
            kit.box((a, 0.0, -0.14), (c, 0.62 if i != door else 0.1, -0.02), 0.0, 0)
            kit.box((a, 2.72, -0.14), (c, 2.95, 0.02), 0.0, 0)
            kit.box((a, 0.1, -0.14), (a + 0.08, 2.72, -0.03), 0.0, 1)
            kit.box((c - 0.08, 0.1, -0.14), (c, 2.72, -0.03), 0.0, 1)
            asleep, kit.asleep = kit.asleep, 0.12
            if i == door:
                m = (a + c) / 2
                kit.box((m - 0.5, 0.1, -0.13), (m + 0.5, 2.1, -0.05), 0.0, 1)
                b.pane(kit, m - 0.34, 1.0, m + 0.34, 1.94, -0.045)
                b.pane(kit, a + 0.08, 2.16, c - 0.08, 2.72, -0.09)
                for s in (-1, 1):
                    x0, x1 = sorted((m + s * 0.56, a + 0.08 if s < 0 else c - 0.08))
                    if x1 - x0 > 0.14:
                        b.pane(kit, x0, 0.7, x1, 2.1, -0.09)
            else:
                b.pane(kit, a + 0.08, 0.62, c - 0.08, 2.72, -0.1)
                # Cloth behind what lies in the window.
                kit.use("canvas", (0.97, 0.92, 0.8))
                _flat(kit, a + 0.08, 0.62, c - 0.08, 1.72, -0.0985)
                if near and what in ("cup", "bread", "book"):
                    with kit.at(0.0, -0.34, 0.01):
                        homes.display(kit, a, c, what)
                kit.use("timber", tone)
                parts = max(2, round((c - a) / 0.8))
                for k in range(1, parts):
                    x = a + (c - a) * k / parts
                    kit.box((x - 0.022, 0.62, -0.11), (x + 0.022, 2.72, -0.06), 0.0, 1)
                kit.box((a + 0.08, 2.14, -0.11), (c - 0.08, 2.19, -0.06), 0.0, 0)
            kit.asleep = asleep
        if near:
            with kit.at(0.0, high - 0.03, deep * 0.52):
                hanging_lamp(kit)


def hanging_lamp(kit, drop=0.5):
    """A lantern on a rod under a ceiling."""
    kit.use("iron")
    kit.tube([(0, 0, 0), (0, -drop, 0)], 0.012, 4)
    with kit.at(0.0, -drop - 0.36, 0.0, turn=45):
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        kit.turned([(0.0, 0.0), (0.09, 0.0), (0.14, 0.28), (0.0, 0.28)], 6)
        kit.use("iron")
        kit.turned([(0.19, 0.28), (0.09, 0.36), (0.0, 0.4)], 6)


def bracket_lamp(kit):
    """A lantern that hangs from an arm of iron on a front."""
    kit.density = 0.0
    kit.use("iron", (0.6, 0.66, 0.62))
    kit.box((-0.03, -0.32, 0.0), (0.03, 0.3, 0.02), 0.0, 1)
    kit.tube([(0, 0.24, 0.0), (0, 0.28, 0.5), (0, 0.24, 0.86)], 0.017, 5)
    kit.tube([(0, -0.28, 0.01), (0, -0.08, 0.1), (0, 0.06, 0.3), (0, 0.25, 0.46)], 0.012, 4)
    with kit.at(0.0, 0.24, 0.84):
        hanging_lamp(kit, 0.14)


# --- oak ------------------------------------------------------------------------------------------

def lath(kit, q, r, wide, z0, z1):
    """A board that lies on a wall from q to r, both (x, y): its face and its
    two long edges."""
    q, r = np.asarray(q, dtype=float), np.asarray(r, dtype=float)
    long = np.linalg.norm(r - q)
    side = np.array([-(r - q)[1], (r - q)[0]]) / long * wide / 2
    rows = [(q - side, r - side, z0), (q - side, r - side, z1), (q + side, r + side, z1), (q + side, r + side, z0)]
    points = [(*c, z) for a, b_, z in rows for c in (a, b_)]
    uv, at = [], 0.0
    for i, wide_ in enumerate((z1 - z0, wide, z1 - z0)):
        uv += [(0, at), (long, at), (long, at + wide_), (0, at + wide_)]
        at += wide_
    kit.add(points, [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(3)], uv)


def window(kit, x, y, wide, high, z=-0.13, up=3, stone=True, across=2):
    """As buildings.window, of fewer faces: nobody sees the backs of its
    bars."""
    a, c, top = x - wide / 2, x + wide / 2, y + high
    with kit.light(0.0):
        b.pane(kit, a, y, c, top, z)
        kit.use("plain", WHITE)
        # The frame: its face and the edge towards the glass.
        out = [(a, y), (c, y), (c, top), (a, top)]
        inn = [(a + 0.07, y + 0.07), (c - 0.07, y + 0.07), (c - 0.07, top - 0.07), (a + 0.07, top - 0.07)]
        points = [(*q, z + 0.05) for q in out + inn] + [(*q, z) for q in inn]
        faces = [[i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i] for i in range(4)]
        faces += [[4 + i, 4 + (i + 1) % 4, 8 + (i + 1) % 4, 8 + i] for i in range(4)]
        kit.add(points, faces, [points[i][:2] for f in faces for i in f])
        for i in range(1, across):
            m = a + wide * i / across
            _flat(kit, m - 0.025, y + 0.07, m + 0.025, top - 0.07, z + 0.014)
        for i in range(1, up):
            m = y + high * i / up
            _flat(kit, a + 0.07, m - 0.018, c - 0.07, m + 0.018, z + 0.012)
        if stone:
            kit.use("concrete", b.STONE)
            lath(kit, (a - 0.09, y - 0.055), (c + 0.09, y - 0.055), 0.11, -0.02, 0.07)
            kit.use("concrete", SAND)
            lath(kit, (a - 0.14, top + 0.1), (c + 0.14, top + 0.1), 0.2, 0.0, 0.03)


def _bar(kit, q, r, wide=0.15, tone=OAK[0]):
    kit.use("plain", tone).shade(0.12)
    lath(kit, q, r, wide, -0.01, 0.042)


def flower_box(kit, wide=0.9, count=11):
    """A box of flowers in front of a window."""
    kit.use("timber", (0.5, 0.38, 0.28))
    kit.box((-wide / 2, 0.0, -0.09), (wide / 2, 0.17, 0.09), 0.0, 0)
    tones = [(0.84, 0.27, 0.27), (0.95, 0.93, 0.88), (0.9, 0.52, 0.62), (0.95, 0.74, 0.3)]
    first = int(kit.rng.integers(0, 4))
    for i in range(count):
        flower = i % 3 != 0
        r = kit.between(0.06, 0.095) * (0.95 if flower else 1.3)
        if flower:
            kit.use("plain", tones[(first + (i % 2)) % 4]).shade(0.1)
        else:
            kit.use("moss", (0.95, 1.0, 0.9))
        with kit.at((i + 0.5) / count * wide - wide / 2, 0.17 + kit.between(0.0, 0.08) + (0.06 if flower else 0.0),
                    kit.between(-0.05, 0.09), turn=kit.between(0, 90), tilt=kit.between(-15, 30)):
            kit.turned([(r, -0.02), (0.0, r * 0.7)], 6)


def timbering(kit, half, low, high, windows, tone, crosses=True):
    """Oak in the wall of one floor: posts, rails, crosses under the windows
    and braces towards the corners. `windows`: (x, y, width, height)."""
    _bar(kit, (-half, low + 0.1), (half, low + 0.1), 0.2, tone)
    _bar(kit, (-half, high - 0.08), (half, high - 0.08), 0.17, tone)
    posts = {round(-half + 0.08, 3), round(half - 0.08, 3)}
    for x, _, w, _ in windows:
        posts |= {round(x - w / 2 - 0.085, 3), round(x + w / 2 + 0.085, 3)}
    for x in posts:
        _bar(kit, (x, low + 0.2), (x, high - 0.16), 0.15, tone)
    if not windows:
        return
    sill, top = windows[0][1] - 0.08, windows[0][1] + windows[0][3] + 0.07
    _bar(kit, (-half, sill), (half, sill), 0.13, tone)
    _bar(kit, (-half, top), (half, top), 0.12, tone)
    for i, (x, _, w, _) in enumerate(windows):
        if crosses and sill - low > 0.5:
            a, c, e, f = x - w / 2, x + w / 2, low + 0.22, sill - 0.07
            if i % 2 == 0:
                _bar(kit, (a, e), (c, f), 0.1, tone)
                _bar(kit, (a, f), (c, e), 0.1, tone)
            else:
                m = (e + f) / 2
                for q, r in (((a, m), (x, f)), ((x, f), (c, m)), ((c, m), (x, e)), ((x, e), (a, m))):
                    _bar(kit, q, r, 0.085, tone)
    first, last = min(windows), max(windows)
    for s, x, w in ((-1, first[0], first[2]), (1, last[0], last[2])):
        edge = x + s * (w / 2 + 0.16)
        if abs(s * half - edge) > 0.34:
            _bar(kit, (edge, low + 0.22), (s * (half - 0.16), top - 0.06), 0.12, tone)


def _peak(kit, half, low, rise, windows, tone):
    """Oak in a gable."""
    _bar(kit, (-half, low + 0.1), (half, low + 0.1), 0.2, tone)
    for part in (0.36, 0.68):
        y = low + rise * part
        w = half * (1 - part)
        _bar(kit, (-w, y), (w, y), 0.14, tone)
    for x, _, w, _ in windows:
        for s in (-1, 1):
            a = x + s * (w / 2 + 0.09)
            _bar(kit, (a, low + 0.2), (a, low + rise * (1 - abs(a) / half) - 0.1), 0.13, tone)
    _bar(kit, (0.0, low + rise * 0.68), (0.0, low + rise - 0.25), 0.14, tone)
    for s in (-1, 1):
        _bar(kit, (s * half * 0.78, low + 0.2), (s * half * 0.5, low + rise * 0.36), 0.11, tone)
        _bar(kit, (s * half * 0.44, low + rise * 0.37), (s * half * 0.2, low + rise * 0.67), 0.11, tone)


# --- an oriel -------------------------------------------------------------------------------------

def oriel(kit, x, low, high, look, near, tone=None, wide=2.1, out=0.75):
    """A bay that hangs on the front from `low` to `high`, on stone and under
    a pointed roof of its own."""
    half, inner = wide / 2, wide / 2 - 0.5
    ring = [(-half, 0.0), (-inner, out), (inner, out), (half, 0.0)]
    layer, by, paint = look
    with kit.light(0.0):
        # What it stands on: rings of stone that grow outwards.
        kit.use("concrete", SAND)
        rows = []
        for t, y in ((0.12, low - 0.95), (0.3, low - 0.8), (0.42, low - 0.5), (0.8, low - 0.28), (1.06, low - 0.1),
                     (1.06, low)):
            rows.append([(x + q * t, y, r * t) for q, r in ring])
        kit.surface(rows)
        floors = max(1, round((high - low) / 2.8))
        step = (high - low) / floors
        for f in range(floors):
            base = low + f * step
            for (ax, az), (cx, cz) in zip(ring, ring[1:]):
                long = math.hypot(cx - ax, cz - az)
                turn = -math.degrees(math.atan2(cz - az, cx - ax))
                with kit.at(x + (ax + cx) / 2, base, (az + cz) / 2, turn=turn):
                    kit.use(layer, paint, by)
                    _flat(kit, -long / 2, 0.0, long / 2, step, 0.0)
                    if tone is not None:
                        for y in (0.07, 0.78, step - 0.09):
                            _bar(kit, (-long / 2, y), (long / 2, y), 0.13, tone)
                    else:
                        kit.use("concrete", SAND)
                        kit.box((-long / 2, 0.66, 0.0), (long / 2, 0.76, 0.05), 0.0, 0)
                        kit.box((-long / 2, step - 0.14, 0.0), (long / 2, step, 0.06), 0.0, 0)
                    b.window(kit, 0.0, 0.84, long - 0.16, step - 1.05, z=0.02, across=2 if long > 1.0 else 1, up=3,
                             paint=WHITE, stone=False, plain=not near, sharp=True)
                    if near and long > 1.0:
                        homes.curtains(kit, 0.0, 0.84, long - 0.16, step - 1.05, 0.02)
        # Posts at its corners.
        for q, r in ring[1:3]:
            kit.use("concrete" if tone is None else "plain", SAND if tone is None else tone)
            kit.box((x + q - 0.06, low, r - 0.07), (x + q + 0.06, high, r + 0.05), 0.0, 1)
        kit.use("concrete", SAND)
        kit.surface([[(x + q * 1.12, high + y, r * 1.14) for q, r in ring] for y in (-0.02, 0.1)])
        kit.use("slates", (0.62, 0.78, 0.7))
        tall = 1.9
        kit.surface([[(x + q * 1.16, high + 0.08, r * 1.18) for q, r in ring],
                     [(x + q * 0.52, high + tall * 0.42, r * 0.5) for q, r in ring],
                     [(x, high + tall, 0.03) for _ in ring]])
        if near:
            kit.use("plain", (0.86, 0.7, 0.34))
            with kit.at(x, high + tall - 0.05, 0.1):
                kit.turned([(0.02, 0.0), (0.02, 0.2), (0.07, 0.27), (0.02, 0.34), (0.0, 0.5)], 7)


# --- a house --------------------------------------------------------------------------------------

def house(walls, kit, wide, seed, top="gable", look=("plaster", "wall", (1, 1, 1)), storeys=3, bays=None,
          oak=None, arches=2, bay_at=None, shutter=None, shop=None, emblem=None, near=True, flat=False, density=8.0,
          ends=(), deep=p.DEEP, flowers=0.5, rose=False, open_ground=None, high=3.75, stone=True, hidden=False):
    """`top`: gable (roof over a pointed wall), step, neck, bell, spout (as
    along the canal) or eaves with dormers. `oak`: 0 to 2 for the tone of its
    timber, or None. `arches`: how many the arcade has, 0 for a plain ground
    floor. `bay_at`: where an oriel hangs. `emblem`: the sign. `near`: with
    all one sees from across the square; `flat`: the frames of its windows
    are. `ends`: the sides (-1, 1) no other house leans on. `hidden`: others
    hide its two lower floors."""
    rng = np.random.default_rng(seed)
    half = wide / 2
    plain = flat or not near
    layer, by, paint = look
    floors = [2.9, 2.75, 2.6][:storeys - 1]
    eave = high + sum(floors)
    jut = 0.3 if oak is not None else 0.0
    tone = OAK[oak] if oak is not None else None
    tint = ROOFS[seed % len(ROOFS)]
    bays = bays or max(2, round(wide / (1.75 if oak is not None else 2.15)))
    step = wide / bays
    w = min(1.06, step - 0.62) if oak is None else min(1.0, step - 0.5)
    windows, y = [], high
    for f, tall in enumerate(floors):
        h = (1.72, 1.55, 1.4)[f] if oak is None else (1.45, 1.35, 1.25)[f]
        row = [(-half + (i + 0.5) * step, y + tall - h - 0.42, w, h) for i in range(bays)]
        if bay_at is not None and f < 2:
            row = [one for one in row if abs(one[0] - bay_at) > 1.05 + w / 2 - 0.05]
        windows.append((y, y + tall, row))
        y += tall
    holes = [(x - w_ / 2, e, x + w_ / 2, e + h) for _, _, row in windows for x, e, w_, h in row]
    rise = half * 1.28 if top == "gable" else (3.5 if top == "eaves" else wide * 0.62)
    # The ground floor.
    if arches:
        with kit.light(density):
            arcade(kit, half, high, arches, ("concrete", "own", SAND) if stone else look, near and not flat)
        _under(kit, half, high, p.ARCADE, near and not flat, shop, seed, arches)
    elif open_ground is not None:
        open_ground(walls, kit, half, high)
    elif near:
        with kit.light(density):
            wall(kit, -half, half, 0.0, high, [(x - 0.55, 0.9, x + 0.55, 2.7) for x, _, _, _ in windows[0][2][1:]]
                 + [(-half + step / 2 - 0.55, 0.0, -half + step / 2 + 0.55, 2.7)], look=look)
        for x, _, _, _ in windows[0][2][1:]:
            b.window(kit, x, 0.9, 1.1, 1.8, plain=plain, paint=WHITE, sharp=True)
        homes.door(kit, -half + step / 2, DOORS[seed % 4], "own", 3, near and not flat)
    else:
        with kit.light(density):
            wall(kit, -half, half, 0.0, high, look=look)
        for i in range(0 if hidden else bays):
            x = -half + (i + 0.5) * step
            if i == seed % bays:
                with kit.light(0.0):
                    kit.use("timber", DOORS[seed % 4])
                    _flat(kit, x - 0.5, 0.0, x + 0.5, 2.3, 0.03)
            else:
                backs._far_window(kit, x, 0.9, 1.15, 1.7, False)
    # The floors above it.
    with b.both(walls, kit, 0.0, 0.0, jut):
        with kit.light(density):
            wall(kit, -half, half, high, eave, holes if near else (), gable=rise if top == "gable" else 0.0, look=look,
                 deep=0.15)
        for _, _, row in windows:
            for x, e, w_, h in row:
                if not near:
                    if not hidden or e > high + 2.9:
                        backs._far_window(kit, x, e, w_, h, density > 1.0)
                    continue
                if plain:
                    b.window(kit, x, e, w_, h, z=-0.13, up=3, paint=WHITE, plain=True, stone=False)
                else:
                    window(kit, x, e, w_, h, stone=oak is None)
                with kit.light(0.0):
                    homes.curtains(kit, x, e, w_, h, -0.13)
                    if shutter is not None:
                        fronts.shutters(kit, x, e, w_, h, *shutter, near=not flat)
                    if rng.random() < flowers:
                        with kit.at(x, e - 0.04, 0.17):
                            flower_box(kit, w_ * 0.95, 11 if not flat else 6)
        with kit.light(0.0):
            peak = []
            if top == "gable":
                peak = [(s * 0.62, eave + 0.55, 0.78, 1.15) for s in (-1, 1)] if wide > 5.0 else \
                    [(0.0, eave + 0.55, 0.9, 1.15)]
                for x, e, w_, h in peak:
                    if not near:
                        backs._far_window(kit, x, e, w_, h, False)
                        continue
                    homes.casing(kit, x - w_ / 2, e, x + w_ / 2, e + h, 0.0, 0.08, 0.05)
                    b.window(kit, x, e, w_, h, z=0.03, across=2, up=2, paint=WHITE, stone=False, plain=plain,
                             sharp=True)
            if oak is not None and density > 1.0:
                for low, upper, row in windows:
                    timbering(kit, half, low, upper, row, tone, near and not flat)
                if top == "gable":
                    _peak(kit, half, eave, rise, peak, tone)
            elif near:
                # A course of stone under each floor, and dressed corners.
                kit.use("concrete", SAND)
                for low, _, _ in windows:
                    kit.box((-half, low - 0.08, 0.0), (half, low + 0.12, 0.08), 0.0, 0)
                if not flat:
                    for s in (-1, 1):
                        for k in range(round((eave - high - 0.2) / 0.46)):
                            long = 0.42 if k % 2 else 0.28
                            kit.use("concrete", SAND).shade(0.05)
                            x0, x1 = sorted((s * half, s * (half - long)))
                            _flat(kit, x0, high + 0.16 + k * 0.46, x1, high + 0.56 + k * 0.46, 0.02)
            if jut:
                # The ends of the beams this floor rests on.
                kit.use("plaster", (0.6, 0.52, 0.44))
                kit.add([(-half, high, -jut), (half, high, -jut), (half, high, 0.0), (-half, high, 0.0)],
                        [[0, 1, 2, 3]], [(0, 0), (wide, 0), (wide, jut), (0, jut)])
                if near:
                    count = round(wide / 0.56)
                    for i in range(count):
                        x = -half + (i + 0.5) * wide / count
                        kit.use("plain", tone).shade(0.1)
                        kit.box((x - 0.075, high - 0.2, -jut), (x + 0.075, high + 0.01, 0.03), 0.0, 2)
                for s in (-1, 1):
                    kit.use(layer, paint, by)
                    with kit.at(s * half, high, -jut / 2, turn=90 * s):
                        _flat(kit, -jut / 2, 0.0, jut / 2, eave - high, 0.0)
    if bay_at is not None:
        with kit.at(0.0, 0.0, jut):
            oriel(kit, bay_at, high + 0.55, high + sum(floors[:2]) - 0.1, look, near and not flat, tone)
    # The sides and the back.
    for s, turn in ((1, 90), (-1, -90)):
        openings = []
        if s in ends and near:
            openings = [(x - 0.5, e, x + 0.5, e + h) for low, _, row in windows for _, e, _, h in row[:1]
                        for x in (-deep * 0.33, 0.0, deep * 0.33)]
        with kit.at(s * half, 0.0, -deep / 2, turn=turn):
            with kit.light(max(0.8, density * (0.6 if s in ends else 0.12))):
                wall(kit, -deep / 2, deep / 2, high if arches and s not in ends else 0.0, eave, openings, look=look,
                     gable=rise if top == "eaves" else 0.0)
            for x0, e, x1, f in openings:
                b.window(kit, (x0 + x1) / 2, e, x1 - x0, f - e, plain=plain, paint=WHITE, sharp=True)
    with b.both(walls, kit, 0.0, 0.0, -deep, turn=180):
        with kit.light(0.8):
            wall(kit, -half, half, 0.0, eave, gable=rise if top == "gable" else (wide * 0.5 if top != "eaves" else 0.0),
                 look=look)
    # The roof.
    if top == "gable":
        coarse, kit.coarse = kit.coarse, kit.coarse or plain
        b.roof(kit, half, eave, eave + rise, jut, -deep, over=0.28, density=3.0 if near else 0.8, paint=tint)
        kit.coarse = coarse
        ridge = eave + rise
    elif top == "eaves":
        ridge = eave + rise
        for front, back in ((0.0, -deep / 2), (-deep, -deep / 2)):
            backs.slope(kit, -half - 0.03, half + 0.03, eave, ridge, front, back, paint=tint, over=0.34,
                        density=(3.0 if near else 0.8) if front == 0.0 else 0.6)
        with kit.light(0.0):
            kit.use("slates", tuple(k * 0.86 for k in tint))
            kit.tube([(-half, ridge, -deep / 2), (half, ridge, -deep / 2)], 0.11, 5 if near else 3)
            count = max(1, round(wide / (2.7 if near else 3.6)))
            for i in range(count):
                homes.dormer(kit, -half + (i + 0.5) * wide / count, eave, near and not flat, tint)
            kit.use("plain", WHITE)
            kit.box((-half, eave - 0.3, 0.0), (half, eave - 0.02, 0.26), 0.0, 0)
            if near:
                kit.use("steel", (0.46, 0.44, 0.4))
                kit.tube([(-half, eave - 0.08, 0.36), (half, eave - 0.08, 0.36)], 0.06, 5)
    else:
        fronts._gable(kit, kit, top, half, eave, rise, look, near and not flat, density, seed)
        ridge = eave + wide * 0.5
        with kit.light(1.5):
            for s in (-1, 1):
                kit.use("slates", tint)
                kit.surface([[(s * half, eave, -0.3), (s * half, eave, -deep)],
                             [(0.0, ridge, -0.3), (0.0, ridge, -deep)]], flip=s < 0)
    # Where a roof falls to both sides its chimney stands near the ridge.
    homes.stack(walls, kit, half - 0.5 if top == "eaves" else half * 0.34, -deep * float(rng.uniform(0.4, 0.6)),
                ridge + 0.75, 0.9, 3 if near else 2, near and not flat)
    if near and not flat:
        with kit.light(0.0):
            kit.use("steel", (0.44, 0.4, 0.36))
            kit.tube([(half - 0.03, eave - 0.1, jut + 0.08), (half - 0.03, high, jut + 0.08), (half - 0.03, high - 0.3,
                     0.09), (half - 0.03, 0.3, 0.09)], 0.045, 5)
            if emblem:
                with kit.at(-half + 0.42, high + 0.62, jut + 0.04):
                    signs.hang(kit, emblem)
            if rose:
                homes.climber(kit, [(-half + 0.3, 0.0), (-half + 0.25, 1.6), (-half + 0.35, 3.4)], homes.ROSES[1], 8,
                        0.2)


# --- rows -------------------------------------------------------------------------------------------

HONEY, ROSE_, SALT, MOSS = (0.95, 0.77, 0.5), (0.9, 0.66, 0.52), (0.95, 0.89, 0.77), (0.72, 0.75, 0.62)
GREEN, RED = ((0.34, 0.45, 0.38), "own"), ((0.56, 0.3, 0.23), "own")
## How houses of a row follow each other: top, look, oak, shutters, arches.
KINDS = [("gable", ("plaster", "own", SALT), 0, None, 2), ("step", ("plaster", "wall", (1, 1, 1)), None, GREEN, 2),
         ("eaves", ("plaster", "own", HONEY), None, GREEN, 3), ("gable", ("plaster", "wall_2", (1, 1, 1)), 1, None, 2),
         ("bell", ("plaster", "own", ROSE_), None, None, 2), ("eaves", ("plaster", "wall", (1, 1, 1)), None, RED, 3),
         ("gable", ("plaster", "own", (0.96, 0.84, 0.64)), 2, None, 2),
         ("spout", ("plaster", "wall_2", (1, 1, 1)), None, GREEN, 2),
         ("neck", ("plaster", "own", MOSS), None, ((0.9, 0.86, 0.76), "own"), 2)]


def row(walls, kit, x0, x1, seed, near=True, flat=False, density=6.0, first=0, storeys=(3, 3), arcades=True,
        emblems=(), ends=(-1, 1), hidden=False):
    """Houses wall to wall from x0 to x1, at z 0."""
    rng = np.random.default_rng(seed)
    widths = []
    while sum(widths) < x1 - x0 - 2.6:
        widths.append(float(rng.uniform(5.2, 7.4)))
    widths = np.array(widths) * (x1 - x0) / sum(widths)
    x = x0
    for i, wide in enumerate(widths):
        top, look, oak, shutter, arches = KINDS[(first + i) % len(KINDS)]
        if density <= 1.0 and top not in ("gable", "eaves"):
            top = "gable"
        if top == "eaves" and wide < 5.8:
            arches = 2
        with b.both(walls, kit, x + wide / 2, 0.0, 0.0):
            house(walls, kit, float(wide), seed + i, top, look, int(rng.integers(storeys[0], storeys[1] + 1)), None,
                    oak,
                  arches if arcades else 0, None, shutter if near else None, None, dict(emblems).get(i), near, flat,
                  density, ends=[s for s, last in ((-1, 0), (1, len(widths) - 1)) if i == last and s in ends],
                  flowers=0.35 if near else 0.0,
                  hidden=hidden(x + wide / 2) if callable(hidden) else hidden)
        x += wide
