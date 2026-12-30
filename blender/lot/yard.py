# SPDX-License-Identifier: GPL-2.0-or-later
"""What stands in back gardens: fences of many kinds, sheds, a greenhouse,
washing on a line. Imported by together.py. Everything faces positive z."""
import math

import numpy as np

import buildings as b

## Wood that has stood outside for years, and what people paint it with.
SILVER = (0.66, 0.69, 0.7)
TAR = (0.36, 0.32, 0.29)
CREAM = (0.86, 0.83, 0.74)
SAGE = (0.5, 0.57, 0.47)
OCHRE = (0.72, 0.64, 0.53)


def boards(kit, x0, x1, high, paint=SILVER, by="own", gaps=(), wide=0.125, lean=0.0):
    """A close fence of upright boards on two rails. `gaps`: places where a
    board has gone."""
    kit.density = 0.0
    kit.use("timber", tuple(p * 0.8 for p in paint), by)
    for x in np.arange(x0 + 0.05, x1, 2.2):
        kit.box((x - 0.05, -0.1, -0.13), (x + 0.05, high - 0.06, -0.03), 0.0, 1)
    for y in (0.32, high - 0.34):
        kit.box((x0, y - 0.045, -0.055), (x1, y + 0.045, -0.015), 0.0, 0)
    count = int((x1 - x0) / wide)
    step = (x1 - x0) / count
    for i in range(count):
        x = x0 + (i + 0.5) * step
        if any(abs(x - g) < step * 0.55 for g in gaps):
            continue
        kit.use("timber", paint, by).shade(0.14)
        top = high + kit.between(-0.035, 0.02)
        tip = lean * kit.between(-1.0, 1.0)
        w = step * 0.47
        points = [(x - w, 0.04, 0.0), (x + w, 0.04, 0.0), (x + w + tip, top, 0.0), (x - w + tip, top, 0.0)]
        front = [(px, py, 0.012) for px, py, _ in points]
        back = [(px, py, -0.012) for px, py, _ in points]
        # Front, top and one side: nobody sees the rest from the lot.
        kit.faceted(front + back, [[0, 1, 2, 3], [3, 2, 6, 7], [1, 5, 6, 2], [4, 0, 3, 7],
                                   [5, 4, 7, 6]], grain=1)


def pickets(kit, x0, x1, high=1.05, paint=CREAM, by="own", gaps=()):
    """A low fence of pointed slats."""
    kit.density = 0.0
    kit.use("timber", tuple(p * 0.9 for p in paint), by)
    for x in np.arange(x0 + 0.05, x1, 1.9):
        kit.box((x - 0.045, -0.1, -0.12), (x + 0.045, high, -0.03), 0.0, 1)
    for y in (0.28, high - 0.27):
        kit.box((x0, y - 0.04, -0.05), (x1, y + 0.04, -0.012), 0.0, 0)
    count = int((x1 - x0) / 0.155)
    for i in range(count):
        x = x0 + (i + 0.5) * (x1 - x0) / count
        if any(abs(x - g) < 0.09 for g in gaps):
            continue
        kit.use("timber", paint, by).shade(0.07)
        w, top = 0.043, high + kit.between(-0.02, 0.02)
        tip = kit.between(-0.012, 0.012)
        front = [(x - w, 0.06, 0.012), (x + w, 0.06, 0.012), (x + w + tip, top - 0.06, 0.012),
                 (x + tip, top, 0.012), (x - w + tip, top - 0.06, 0.012)]
        back = [(px, py, -0.012) for px, py, _ in front]
        kit.faceted(front + back, [[0, 1, 2, 3, 4], [6, 5, 9, 8, 7], [1, 6, 7, 2], [5, 0, 4, 9]],
                    grain=1)


def sheets(kit, x0, x1, high, paints):
    """Old corrugated sheets set on edge, each from somewhere else."""
    kit.density = 0.0
    x = x0
    while x < x1 - 0.2:
        w = min(kit.between(0.85, 1.05), x1 - x)
        paint = paints[int(kit.rng.integers(len(paints)))]
        top, tilt = high + kit.between(-0.14, 0.1), kit.between(-0.02, 0.02)
        kit.use("sheet", paint).shade(0.08)
        z = kit.between(-0.02, 0.02)
        # The folds run along x in the picture, upright on the fence.
        p = [(x, 0.02, z), (x + w + 0.05, 0.02, z), (x + w + 0.05 + tilt, top, z), (x + tilt, top, z)]
        flat = [(0, 0), (0, -(w + 0.05)), (top, -(w + 0.05)), (top, 0)]
        kit.add(p, [[0, 1, 2, 3]], flat)
        kit.add(p[::-1], [[0, 1, 2, 3]], flat[::-1])
        x += w
    kit.use("timber", TAR)
    kit.box((x0, high - 0.4, 0.02), (x1, high - 0.32, 0.06), 0.0, 0)
    for x in np.arange(x0 + 0.1, x1, 2.4):
        kit.box((x - 0.05, 0.0, -0.13), (x + 0.05, high + 0.04, -0.04), 0.0, 1)


def wires(kit, x0, x1, high=1.2):
    """Posts with wire between them; plants grow through it in the game."""
    kit.density = 0.0
    for i, x in enumerate(np.arange(x0 + 0.05, x1 + 0.01, 2.3)):
        kit.use("concrete", (0.86, 0.85, 0.8))
        with kit.at(x, 0.0, 0.0, roll=kit.between(-3, 3)):
            kit.box((-0.05, -0.1, -0.05), (0.05, high + 0.08, 0.05), 0.0, 1)
    kit.use("steel", (0.55, 0.56, 0.55))
    for k in range(5):
        y = 0.18 + k * (high - 0.2) / 4
        pts = [(x, y - 0.03 * math.sin(i * 1.7 + k) ** 2, 0.0)
               for i, x in enumerate(np.linspace(x0, x1, 7))]
        kit.tube(pts, 0.007, 3, caps=False)


def low_wall(walls, kit, x0, x1, high=1.15):
    """Brick with a coping, a few of its bricks gone."""
    with walls.light(5.0):
        b.wall(walls, x0, x1, 0.0, high, paint=(0.7, 0.48, 0.35))
    with walls.at(0.0, 0.0, -0.22, turn=180), walls.light(0.0):
        b.wall(walls, -x1, -x0, 0.0, high, paint=(0.7, 0.48, 0.35))
    kit.density = 0.0
    x = x0
    while x < x1 - 0.1:
        w = min(0.62, x1 - x)
        kit.use("concrete", (0.78, 0.76, 0.71)).shade(0.06)
        if kit.rng.random() > 0.08:
            kit.box((x + 0.004, high, -0.27), (x + w - 0.004, high + 0.07, 0.05), 0.012, 0)
        x += w


def garden_gate(kit, x, wide=0.95, high=1.5, paint=(1, 1, 1), by="accent", open_=0.0):
    kit.density = 0.0
    kit.use("timber", TAR)
    for s in (-1, 1):
        kit.box((x + s * (wide / 2 + 0.06) - 0.055, -0.1, -0.06), (x + s * (wide / 2 + 0.06) + 0.055, high + 0.12, 0.05), 0.012, 1)
    with kit.at(x - wide / 2, 0.0, 0.0, turn=-open_):
        n = 7
        for i in range(n):
            kit.use("timber", paint, by).shade(0.08)
            a = i * wide / n
            top = high - 0.12 * abs(2 * (i + 0.5) / n - 1) ** 2
            kit.box((a + 0.004, 0.07, -0.012), (a + wide / n - 0.004, top, 0.012), 0.0, 1)
        kit.use("timber", tuple(p * 0.85 for p in paint), by)
        for y in (0.3, high - 0.35):
            kit.box((0.02, y - 0.05, 0.012), (wide - 0.02, y + 0.05, 0.04), 0.008, 0)
        kit.beam((0.05, 0.36, 0.026), (wide - 0.05, high - 0.42, 0.026), 0.025, 0.09, 0.0)
        kit.use("iron")
        kit.box((wide - 0.16, high - 0.6, 0.04), (wide - 0.03, high - 0.56, 0.06), 0.0)


def shed(kit, wide=2.4, deep=1.9, eave=1.85, ridge=2.35, paint=SILVER, by="own", door=-0.5,
         window=0.6, felt=(0.42, 0.42, 0.41), layer="carvel", ridge_along="z", door_paint=None):
    """A garden shed of boards with a felt roof, a door and a small window.
    `door` and `window` say where they sit, in halves of its front."""
    kit.density = 14.0
    half = wide / 2
    if ridge_along == "z":
        front = dict(gable=ridge - eave)
        sides = eave
    else:
        front, sides = {}, eave
    b.wall(kit, -half, half, 0.0, eave, layer=layer, paint=paint, by=by, **front)
    for s, turn in ((1, 90), (-1, -90)):
        with kit.at(s * half, 0.0, -deep / 2, turn=turn):
            b.wall(kit, -deep / 2, deep / 2, 0.0, sides, layer=layer, paint=paint, by=by)
    with kit.at(0.0, 0.0, -deep, turn=180), kit.light(3.0):
        b.wall(kit, -half, half, 0.0, eave, layer=layer, paint=paint, by=by, **front)
    kit.density = 0.0
    kit.use("timber", tuple(p * 0.86 for p in paint), by)
    for s in (-1, 1):
        kit.box((s * half - 0.045, 0.0, -0.05), (s * half + 0.045, eave, 0.03), 0.01, 1)
    x = door * half
    b.dark(kit, x - 0.42, 0.06, x + 0.42, 1.76, 0.008)
    for i in range(6):
        kit.use("timber", door_paint or paint, by if door_paint is None else "own").shade(0.09)
        kit.box((x - 0.4 + i * 0.134, 0.08, 0.008), (x - 0.4 + i * 0.134 + 0.126, 1.73, 0.032), 0.0, 1)
    kit.use("iron")
    for y in (0.45, 1.4):
        kit.box((x - 0.4, y - 0.025, 0.03), (x + 0.12, y + 0.025, 0.042), 0.0, 0)
    kit.block((x + 0.3, 0.95, 0.045), (0.05, 0.1, 0.05), 0.012)
    if window is not None:
        x = window * half
        b.pane(kit, x - 0.26, 1.0, x + 0.26, 1.48, 0.012, "glass")
        kit.use("timber", CREAM)
        for low, top in (((x - 0.31, 0.95, 0.0), (x - 0.25, 1.53, 0.045)),
                         ((x + 0.25, 0.95, 0.0), (x + 0.31, 1.53, 0.045)),
                         ((x - 0.31, 0.94, 0.0), (x + 0.31, 1.0, 0.06)),
                         ((x - 0.31, 1.48, 0.0), (x + 0.31, 1.54, 0.045)),
                         ((x - 0.015, 1.0, 0.0), (x + 0.015, 1.48, 0.035))):
            kit.box(low, top, 0.007)
    # The roof: boards under felt, held down by battens.
    over = 0.14
    turn = 0 if ridge_along == "z" else 90
    span, long = (half, deep) if ridge_along == "z" else (deep / 2, wide)
    with kit.at(0.0, 0.0, 0.0 if turn == 0 else -deep / 2, turn=turn):
        z0, z1 = (over, -long - over) if turn == 0 else (long / 2 + over, -long / 2 - over)
        slope = (ridge - eave) / span
        for s in (-1, 1):
            low = (s * (span + over), eave - slope * over)
            points = [(*low, z0), (0.0, ridge, z0), (0.0, ridge, z1), (*low, z1)]
            under = [(px, py - 0.045, pz) for px, py, pz in points]
            kit.use("plaster", felt).shade(0.05)
            faces = [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [2, 6, 7, 3], [3, 7, 4, 0]]
            if s < 0:
                faces = [f[::-1] for f in faces]
            kit.faceted(points + under, [f[::-1] for f in faces], grain=2)
            kit.use("timber", TAR)
            for z in np.linspace(z0 - 0.03, z1 + 0.03, 3):
                kit.beam((low[0], low[1] + 0.012, z), (0.0, ridge + 0.012, z), 0.035, 0.018, 0.0)


def greenhouse(kit, wide=2.2, deep=3.0, eave=1.45, ridge=2.15):
    """White bars and glass on a low sill of bricks."""
    kit.density = 0.0
    half = wide / 2
    kit.use("concrete", (0.7, 0.52, 0.42))
    kit.box((-half - 0.05, 0.0, -deep - 0.05), (half + 0.05, 0.32, 0.05), 0.012, 0)
    kit.use("plain", (0.5, 0, 0), "glass")
    outline = [(-half, 0.32), (half, 0.32), (half, eave), (0.0, ridge), (-half, eave)]
    kit.add([(x, y, 0.0) for x, y in outline], [[0, 1, 2, 3, 4]], outline)
    for s in (-1, 1):
        side = [(s * half, 0.32, 0.0), (s * half, 0.32, -deep), (s * half, eave, -deep), (s * half, eave, 0.0)]
        top = [(s * half, eave, 0.0), (s * half, eave, -deep), (0.0, ridge, -deep), (0.0, ridge, 0.0)]
        for ring in (side, top):
            kit.add(ring if s > 0 else ring[::-1], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
    kit.use("timber", (0.93, 0.92, 0.88))
    t = 0.022
    for x in np.linspace(-half, half, 5):
        top = eave + (ridge - eave) * (1 - abs(x) / half)
        kit.box((x - t, 0.32, -0.012), (x + t, top, 0.028), 0.0, 1)
    for z in np.linspace(0.0, -deep, 6):
        for s in (-1, 1):
            kit.box((s * half - t, 0.32, z - t), (s * half + t, eave, z + t), 0.0, 1)
            kit.beam((s * half, eave, z), (0.0, ridge, z), 0.035, 0.04, 0.0)
    for x, y in ((-half, eave), (half, eave), (0.0, ridge)):
        kit.box((x - 0.03, y - 0.03, -deep), (x + 0.03, y + 0.03, 0.03), 0.0, 2)


def cloth(kit, x, top, wide, long, paint, layer="canvas", blow=0.12, folds=2.0, shape=None):
    """A piece of washing pegged to a line that runs along x."""
    kit.use(layer, paint)
    rng = kit.rng
    a, c = rng.uniform(0, 6.28, 2)
    ni, nj = 6, 9
    rows = []
    for i in range(ni):
        t = 1.0 - i / (ni - 1)
        row = []
        for j in range(nj):
            u = j / (nj - 1) - 0.5
            w = wide * (1.0 if shape is None else shape(t))
            sag = 0.03 * math.sin((u + 0.5) * math.pi) * (1 - t)
            row.append((x + u * w, top - t * long - sag,
                        t * blow * math.sin(u * folds * 6.28 + a) * 0.6 + t * t * blow * math.sin(c)))
        rows.append(row)
    kit.surface(rows)
    kit.surface(rows, flip=True)
    kit.use("timber", (0.8, 0.68, 0.5))
    for s in (-0.42, 0.42):
        kit.box((x + s * wide - 0.008, top - 0.045, -0.012), (x + s * wide + 0.008, top + 0.03, 0.012), 0.0)


def shirt(kit, x, top, paint, size=1.0):
    """A shirt hung up by its hem, arms down."""
    cloth(kit, x, top, 0.56 * size, 0.72 * size, paint, blow=0.07)
    for s in (-1, 1):
        kit.use("canvas", tuple(p * 0.94 for p in paint))
        points = [(x + s * 0.27 * size, top - 0.5 * size, 0.02), (x + s * 0.27 * size, top - 0.72 * size, 0.02),
                  (x + s * 0.43 * size, top - 1.02 * size, 0.05), (x + s * 0.52 * size, top - 0.93 * size, 0.05)]
        order = [0, 1, 2, 3] if s > 0 else [3, 2, 1, 0]
        uv = [(points[i][0], points[i][1]) for i in order]
        kit.add(points, [order], uv)
        kit.add(points, [order[::-1]], uv[::-1])


def washing(kit, x0, x1, z, what, high=1.95):
    """A line between two posts with the washing of the day."""
    kit.density = 0.0
    kit.use("steel", (0.62, 0.65, 0.62))
    for x in (x0, x1):
        with kit.at(x, 0.0, z):
            kit.turned([(0.035, -0.05), (0.035, high + 0.1), (0.0, high + 0.12)], 8)
            kit.tube([(0.0, high + 0.02, -0.3), (0.0, high + 0.02, 0.3)], 0.018, 5)
    def line(x):
        t = (x - x0) / (x1 - x0)
        return high - 0.32 * 4 * t * (1 - t) * 0.6
    kit.rope([(x, line(x), z) for x in np.linspace(x0, x1, 9)], 0.01)
    with kit.at(0.0, 0.0, z):
        for kind, at, paint in what:
            x = x0 + (x1 - x0) * at
            if kind == "sheet":
                cloth(kit, x, line(x), 1.7, 1.25, paint, folds=2.2, blow=0.09)
            elif kind == "towel":
                cloth(kit, x, line(x), 0.62, 0.95, paint, folds=1.0)
            elif kind == "shirt":
                shirt(kit, x, line(x), paint)
            elif kind == "small":
                shirt(kit, x, line(x), paint, 0.62)
            else:
                # Trousers: two legs.
                for s in (-1, 1):
                    cloth(kit, x + s * 0.12, line(x), 0.21, 1.0, paint, folds=0.6, blow=0.05)


def wigwam(kit, high=1.9):
    """Sticks for beans."""
    kit.density = 0.0
    kit.use("timber", (0.7, 0.58, 0.42))
    for i in range(6):
        a = i / 6 * 2 * math.pi
        kit.tube([(math.sin(a) * 0.42, 0.0, math.cos(a) * 0.42), (-math.sin(a) * 0.05, high, -math.cos(a) * 0.05)],
                 0.012, 3)


def compost(kit):
    """A heap between slats."""
    kit.density = 0.0
    for y in (0.14, 0.36, 0.58, 0.8):
        kit.use("timber", SILVER).shade(0.12)
        kit.box((-0.6, y - 0.08, -0.02), (0.6, y + 0.07, 0.02), 0.0, 0)
        kit.box((-0.6, y - 0.08, -1.12), (0.6, y + 0.07, -1.08), 0.0, 0)
        for s in (-1, 1):
            kit.box((s * 0.6 - 0.02, y - 0.08, -1.1), (s * 0.6 + 0.02, y + 0.07, 0.0), 0.0, 2)
    kit.use("bark", (0.7, 0.62, 0.45))
    kit.turned([(0.62, 0.55), (0.45, 0.78), (0.2, 0.92), (0.0, 0.95)], 9)


def ladder(kit, long=2.6):
    kit.density = 0.0
    kit.use("timber", (0.76, 0.66, 0.5))
    for s in (-0.2, 0.2):
        kit.box((s - 0.02, 0.0, -0.03), (s + 0.02, long, 0.03), 0.0, 1)
    for y in np.arange(0.25, long, 0.3):
        kit.box((-0.2, y - 0.015, -0.015), (0.2, y + 0.015, 0.015), 0.0, 0)


def hutch(kit):
    """A house for rabbits, on legs."""
    kit.density = 0.0
    kit.use("timber", (0.68, 0.56, 0.42))
    kit.box((-0.6, 0.35, -0.55), (0.6, 0.95, 0.0), 0.015, 0)
    for x in (-0.55, 0.55):
        for z in (-0.5, -0.05):
            kit.box((x - 0.03, 0.0, z - 0.03), (x + 0.03, 0.36, z + 0.03), 0.0, 1)
    kit.use("netting", (0.5, 0.5, 0.46))
    kit.box((-0.52, 0.42, 0.0), (0.12, 0.88, 0.012), 0.0, 0)
    kit.use("timber", (0.6, 0.48, 0.36))
    kit.box((0.18, 0.42, 0.0), (0.53, 0.88, 0.02), 0.008, 1)
    kit.use("plaster", (0.4, 0.42, 0.4))
    kit.solid([(-0.7, 0.98, 0.1), (0.7, 0.98, 0.1), (0.7, 1.08, -0.65), (-0.7, 1.08, -0.65),
               (-0.7, 1.01, 0.1), (0.7, 1.01, 0.1), (0.7, 1.11, -0.65), (-0.7, 1.11, -0.65)],
              [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 0.0)


def pot(kit, high=0.3, paint=(0.74, 0.44, 0.31)):
    """A clay pot with something in flower."""
    kit.density = 0.0
    kit.use("plaster", paint)
    r = high * 0.52
    kit.turned([(r * 0.7, 0.0), (r, high * 0.8), (r * 1.12, high * 0.8), (r * 1.12, high), (r * 0.95, high),
                (r * 0.9, high * 0.85), (0.0, high * 0.85)], 10)
