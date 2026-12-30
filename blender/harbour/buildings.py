# SPDX-License-Identifier: GPL-2.0-or-later
"""What is built on land: brick stores, the hut on the quay, houses, sheds,
the crane of the docks. Imported by build.py.

A building is written into two kits at once, because a mesh uses one set of
materials: `walls` gets its brick, `kit` all the rest. It stands with the
middle of its front on the origin and faces positive z.
"""
import math
from contextlib import contextmanager

import numpy as np

STONE = (0.8, 0.78, 0.73)
FRAME = (0.9, 0.89, 0.84)
## Bricks as they are burnt, and whitewashed.
BRICK = [(0.78, 0.44, 0.31), (0.66, 0.36, 0.27), (0.8, 0.56, 0.4)]
WHITEWASH = (0.98, 0.96, 0.92)
SLATE = (0.82, 0.85, 0.9)
TILE = (1.0, 0.6, 0.48)


@contextmanager
def both(walls, kit, *args, **moves):
    with walls.at(*args, **moves), kit.at(*args, **moves):
        yield


def wall(kit, x0, x1, y0, y1, holes=(), z=0.0, deep=0.16, layer="brick", paint=(1, 1, 1),
         by="own", gable=0.0):
    """A wall that faces positive z, with openings (x0, y0, x1, y1) whose
    sides reach `deep` metres back, and a pointed top `gable` metres high."""
    kit.use(layer, paint, by)
    xs = sorted({x0, x1, *[h[0] for h in holes], *[h[2] for h in holes]})
    ys = sorted({y0, y1, *[h[1] for h in holes], *[h[3] for h in holes]})
    points, faces, uv, light, charts = [], [], [], [], []

    def face(ring, at, lie, chart):
        faces.append(list(range(len(points), len(points) + len(ring))))
        points.extend(ring)
        uv.extend(at)
        light.extend(lie)
        charts.append(chart)

    for a, b in zip(xs, xs[1:]):
        for c, d in zip(ys, ys[1:]):
            mx, my = (a + b) / 2, (c + d) / 2
            if any(h[0] < mx < h[2] and h[1] < my < h[3] for h in holes):
                continue
            ring = [(a, c), (b, c), (b, d), (a, d)]
            face([(x, y, z) for x, y in ring], ring, [(x - x0, y - y0) for x, y in ring], 0)
    if gable > 0.0:
        ring = [(x0, y1), (x1, y1), ((x0 + x1) / 2, y1 + gable)]
        face([(x, y, z) for x, y in ring], ring, [(x - x0, y - y0) for x, y in ring], 0)
    sizes = [(x1 - x0, y1 - y0 + gable)]
    for h in holes:
        a, c, b, d = h
        chart = len(sizes)
        sizes.append((deep, 2 * (b - a) + 2 * (d - c)))
        run = 0.0
        for (px, py), (qx, qy) in (((a, d), (b, d)), ((b, d), (b, c)), ((b, c), (a, c)),
                                   ((a, c), (a, d))):
            long = abs(qx - px) + abs(qy - py)
            ring = [(px, py, z), (qx, qy, z), (qx, qy, z - deep), (px, py, z - deep)]
            if py == qy:
                at = [(px, 0.0), (qx, 0.0), (qx, deep), (px, deep)]
            else:
                at = [(0.0, py), (0.0, qy), (deep, qy), (deep, py)]
            face(ring, at, [(0.0, run), (0.0, run + long), (deep, run + long), (deep, run)], chart)
            run += long
    kit.add(points, faces, uv, light, charts, sizes)


def pane(kit, x0, y0, x1, y1, z, by="lit"):
    """Glass. One that is `lit` shines at night, sooner or later by chance; a
    part of them, `kit.asleep`, stays dark, and the others are not alike."""
    first, dim, warm = kit.between(0.1, 1.0), 0.0, 0.0
    if by == "lit" and kit.asleep > 0.0:
        dim = 1.0 if kit.between(0.0, 1.0) < kit.asleep else kit.between(0.0, 0.75)
        warm = kit.between(0.0, 1.0)
    kit.use("plain", (first, dim, warm), by)
    kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
            [(0, 0), (1, 0), (1, 1), (0, 1)])


def window(kit, x, y, wide, high, z=-0.14, across=2, up=3, paint=FRAME, by="own", thin=0.045,
           stone=True, plain=False, sharp=False):
    """What is in an opening of a wall: frame, bars and glass; a sill below it
    and a beam above. `x` is its middle and `y` its bottom. `sharp`: without
    rounded edges."""
    a, b = x - wide / 2, x + wide / 2
    with kit.light(0.0):
        pane(kit, a, y, b, y + high, z)
        kit.use("plain", paint, by)
        if plain:
            # Far away the frame and its bars are flat.
            t = thin * 1.3

            def strip(x0, y0, x1, y1):
                kit.add([(x0, y0, z + 0.02), (x1, y0, z + 0.02), (x1, y1, z + 0.02),
                         (x0, y1, z + 0.02)], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])

            for x0, y0, x1, y1 in ((a, y, a + t, y + high), (b - t, y, b, y + high),
                                   (a + t, y, b - t, y + t), (a + t, y + high - t, b - t, y + high)):
                strip(x0, y0, x1, y1)
            for i in range(1, across):
                at = a + wide * i / across
                strip(at - thin / 2, y + t, at + thin / 2, y + high - t)
            for i in range(1, up):
                at = y + high * i / up
                strip(a + t, at - thin / 2, b - t, at + thin / 2)
            if stone:
                kit.use("concrete", STONE)
                kit.box((a - 0.09, y - 0.11, -0.05), (b + 0.09, y, 0.07), 0.0, 0)
            return
        t = thin * 1.5
        edge = 0.0 if sharp else 0.006
        for low, top in (((a, y, z - 0.02), (a + t, y + high, z + 0.05)),
                         ((b - t, y, z - 0.02), (b, y + high, z + 0.05)),
                         ((a + t, y, z - 0.02), (b - t, y + t, z + 0.05)),
                         ((a + t, y + high - t, z - 0.02), (b - t, y + high, z + 0.05))):
            kit.box(low, top, edge)
        for i in range(1, across):
            at = a + wide * i / across
            kit.box((at - thin / 2, y + t, z - 0.01), (at + thin / 2, y + high - t, z + 0.03), 0.0)
        for i in range(1, up):
            at = y + high * i / up
            kit.box((a + t, at - thin / 2, z - 0.01), (b - t, at + thin / 2, z + 0.028), 0.0)
        if stone:
            kit.use("concrete", STONE)
            kit.box((a - 0.09, y - 0.11, -0.13), (b + 0.09, y, 0.07), 0.0 if sharp else 0.012, 0)
            kit.box((a - 0.16, y + high, -0.1), (b + 0.16, y + high + 0.2, 0.025),
                    0.0 if sharp else 0.012, 0)


def dark(kit, x0, y0, x1, y1, z):
    """Nothing but darkness behind an opening, so that no gap shows light."""
    with kit.light(0.0):
        kit.use("plain", (0.09, 0.085, 0.08))
        kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
                [(0, 0), (1, 0), (1, 1), (0, 1)])


def room(kit, x0, x1, high, deep):
    """What one sees through an open gate: floor, walls and beams of a hall."""
    with kit.light(0.0):
        kit.use("plaster", (0.42, 0.39, 0.35))
        kit.surface([[(x0, 0.0, 0.0), (x0, 0.0, -deep)], [(x0, high, 0.0), (x0, high, -deep)]])
        kit.surface([[(x1, 0.0, -deep), (x1, 0.0, 0.0)], [(x1, high, -deep), (x1, high, 0.0)]])
        kit.surface([[(x0, 0.0, -deep), (x1, 0.0, -deep)], [(x0, high, -deep), (x1, high, -deep)]])
        kit.use("concrete", (0.5, 0.48, 0.45))
        kit.surface([[(x0, 0.01, 0.0), (x1, 0.01, 0.0)], [(x0, 0.01, -deep), (x1, 0.01, -deep)]])
        kit.use("timber", (0.4, 0.33, 0.27))
        kit.surface([[(x0, high, -deep), (x1, high, -deep)], [(x0, high, 0.0), (x1, high, 0.0)]])


def gate(kit, x, wide, high, z=-0.1, paint=(0.34, 0.42, 0.38), by="own", board=0.17):
    """A gate with two leaves of upright boards, braced, on iron straps."""
    dark(kit, x - wide / 2 - 0.05, 0.0, x + wide / 2 + 0.05, high + 0.06, z - 0.05)
    with kit.light(0.0):
        for s in (-1, 1):
            a, b = sorted((x + s * 0.008, x + s * wide / 2))
            count = max(4, round((b - a) / board))
            step = (b - a) / count
            for i in range(count):
                kit.use("timber", paint, by).shade(0.1)
                kit.box((a + i * step + 0.003, 0.05, z - 0.04), (a + (i + 1) * step - 0.003, high, z),
                        0.006, 1)
            kit.use("timber", tuple(c * 0.93 for c in paint), by)
            for y in (0.32, high * 0.5, high - 0.32):
                kit.box((a + 0.05, y - 0.08, z), (b - 0.05, y + 0.08, z + 0.035), 0.008, 0)
            out = b if s > 0 else a
            hinge = a if s > 0 else b
            for low, top in ((0.4, high * 0.5 - 0.08), (high * 0.5 + 0.08, high - 0.4)):
                kit.beam((out - s * 0.12, low, z + 0.017), (hinge + s * 0.14, top, z + 0.017), 0.034,
                         0.13, 0.006)
            kit.use("iron")
            for y in (0.32, high - 0.32):
                kit.box((out - s * 0.75, y - 0.035, z + 0.035), (out, y + 0.035, z + 0.047), 0.003, 0)
            kit.tube([(x + s * 0.12, high * 0.42, z + 0.05), (x + s * 0.12, high * 0.42 + 0.03, z + 0.09),
                      (x + s * 0.12, high * 0.42 + 0.22, z + 0.09),
                      (x + s * 0.12, high * 0.42 + 0.25, z + 0.05)], 0.012, 5)


def roof(kit, half, eave, ridge, front, back, over=0.35, layer="slates", paint=SLATE,
         density=5.0, by="own", thick=0.1):
    """A saddle roof whose ridge runs along z, with its boards at the gables."""
    rise = (ridge - eave) / half
    low = eave - rise * over
    for s in (-1, 1):
        with kit.light(density):
            kit.use(layer, paint, by)
            rows = [[(s * (half + over), low, front + over), (s * (half + over), low, back - over)],
                    [(0.0, ridge, front + over), (0.0, ridge, back - over)]]
            rows = [[tuple(np.array(r[0]) * (1 - t) + np.array(r[1]) * t)
                     for t in np.linspace(0, 1, 2 if kit.coarse else 7)] for r in rows]
            kit.surface(rows, flip=s < 0)
        with kit.light(0.0):
            if kit.coarse:
                continue
            # Boards under the slates, where the roof hangs over a gable.
            kit.use("timber", (0.55, 0.5, 0.44))
            for z0, z1 in ((front + over, front - 0.3), (back + 0.3, back - over)):
                kit.surface([[(s * (half + over), low - 0.03, z0), (s * (half + over), low - 0.03, z1)],
                             [(0.0, ridge - 0.03, z0), (0.0, ridge - 0.03, z1)]], flip=s > 0)
            kit.use("timber", (0.8, 0.78, 0.72))
            for z in (front + over, back - over):
                kit.beam((s * (half + over), low - thick * 0.5, z), (0.0, ridge - thick * 0.5, z), 0.05,
                         thick * 1.7, 0.006)
            kit.use("steel", (0.5, 0.52, 0.52))
            x = s * (half + over + 0.05)
            kit.tube([(x, low - 0.03, front + over), (x, low - 0.03, back - over)], 0.065, 6)
            kit.tube([(x, low - 0.05, front - 0.05), (s * (half + 0.09), low - 0.45, front - 0.05),
                      (s * (half + 0.09), 0.1, front - 0.05)], 0.045, 6)
    with kit.light(0.0):
        kit.use(layer, tuple(c * 0.9 for c in paint), by)
        kit.tube([(0.0, ridge, z) for z in np.linspace(front + over, back - over, 3)], 0.1, 6)


def sign(kit, x, y, wide, high, z=0.02):
    """A field painted on a wall long ago, with an anchor in it and no words."""
    with kit.light(8.0):
        kit.use("plaster", (0.86, 0.84, 0.78))
        kit.box((x - wide / 2, y, z - 0.02), (x + wide / 2, y + high, z), 0.0, 0)
    with kit.light(0.0):
        kit.use("plaster", (0.9, 0.9, 0.9), by="accent")
        t = high * 0.07
        for low, top in (((x - wide / 2, y), (x + wide / 2, y + t)),
                         ((x - wide / 2, y + high - t), (x + wide / 2, y + high))):
            kit.box((*low, z - 0.01), (*top, z + 0.004), 0.0, 0)
        c = y + high * 0.5
        r = high * 0.3
        kit.box((x - r * 0.09, c - r, z), (x + r * 0.09, c + r * 0.62, z + 0.006), 0.0)
        kit.box((x - r * 0.42, c + r * 0.34, z), (x + r * 0.42, c + r * 0.48, z + 0.006), 0.0)
        with kit.at(x, c + r * 0.8, z, tilt=90):
            kit.turned([(r * 0.1, 0.0), (r * 0.1, 0.006), (r * 0.22, 0.006), (r * 0.22, 0.0)][::-1], 12)
        arc = [(x + math.sin(a) * r * 0.85, c - r * 0.18 - math.cos(a) * r * 0.85, z)
               for a in np.linspace(-1.25, 1.25, 11)]
        for a, b in zip(arc, arc[1:]):
            kit.beam(a, b, 0.012, r * 0.17, 0.0)
        for s in (-1, 1):
            tip = np.array(arc[-1] if s > 0 else arc[0])
            kit.add([tip + (s * r * 0.24, -r * 0.14, 0.006), tip + (s * r * 0.02, r * 0.32, 0.006),
                     tip + (-s * r * 0.24, -r * 0.02, 0.006)], [[0, 1, 2] if s > 0 else [2, 1, 0]],
                    [(0, 0), (0.1, 0), (0, 0.1)])


def store(walls, kit, wide=9.4, eave=5.2, ridge=8.9, depth=24.0, with_sign=False, detail=True,
          gate_paint=(0.5, 0.63, 0.57), density=9.0):
    """One bay of a brick store: a gable with a gate, a door to the loft with
    its beam, and windows in tall openings."""
    half = wide / 2
    g = 1.75
    tint = BRICK[0]
    holes = [(-g, 0.0, g, 3.1)]
    side = [-half + 1.35, half - 1.35]
    for x in side:
        holes.append((x - 0.5, 1.3, x + 0.5, 3.0))
    holes.append((-0.75, 3.95, 0.75, eave - 0.02))
    if not with_sign:
        for x in side:
            holes.append((x - 0.45, 3.9, x + 0.45, eave - 0.2))
    with walls.light(density):
        wall(walls, -half, half, 0.0, eave, holes, gable=ridge - eave, paint=tint)
        # The other sides are plain, with pillars.
        with walls.at(0.0, 0.0, -depth, turn=180), walls.light(3.0):
            wall(walls, -half, half, 0.0, eave, z=0.0, gable=ridge - eave, paint=tint)
    with walls.light(0.0):
        walls.use("brick", tuple(c * 0.93 for c in tint))
        for s in (-1, 1):
            walls.box((s * half - 0.28, 0.0, -0.05), (s * half + 0.28, eave + 0.25, 0.09), 0.015, 1)
        walls.box((-half + 0.28, 3.42, -0.05), (-0.9, 3.55, 0.05), 0.01, 0)
        walls.box((0.9, 3.42, -0.05), (half - 0.28, 3.55, 0.05), 0.01, 0)
        # Steps of brick along the slope of the gable.
        count = 13
        for i in range(count):
            for s in (-1, 1):
                t = (i + 0.5) / count
                x, y = s * half * (1 - t), eave + (ridge - eave) * t
                walls.box((x - half / count * 0.62, y - 0.42, -0.02),
                          (x + half / count * 0.62, y - 0.14, 0.055), 0.0, 0)
    with kit.light(0.0):
        kit.use("concrete", STONE)
        kit.box((-half - 0.02, 0.0, -0.02), (-g - 0.2, 0.42, 0.13), 0.02, 0)
        kit.box((g + 0.2, 0.0, -0.02), (half + 0.02, 0.42, 0.13), 0.02, 0)
        for s in (-1, 1):
            kit.box((s * g - 0.0, 0.0, -0.1), (s * (g + 0.22), 3.1, 0.06), 0.015, 1)
            with kit.at(s * (g + 0.14), 0.0, 0.2):
                kit.use("concrete", STONE)
                kit.turned([(0.17, 0.0), (0.16, 0.35), (0.12, 0.5), (0.0, 0.55)], 9)
        kit.use("steel", (0.32, 0.34, 0.35))
        kit.box((-g - 0.3, 3.1, -0.12), (g + 0.3, 3.36, 0.05), 0.012, 0)
        for i in range(9):
            with kit.at(-g - 0.1 + i * (2 * g + 0.2) / 8, 3.23, 0.05, tilt=90):
                kit.turned([(0.03, 0.0), (0.024, 0.016), (0.0, 0.022)], 6)
    gate(kit, 0.0, 2 * g, 3.06, paint=gate_paint)
    # The door of the loft and the beam over it.
    dark(kit, -0.76, 3.94, 0.76, eave, -0.15)
    with kit.light(0.0):
        for i in range(8):
            kit.use("timber", gate_paint).shade(0.1)
            kit.box((-0.74 + i * 0.185, 4.0, -0.12), (-0.56 + i * 0.185, eave, -0.08), 0.005, 1)
        kit.use("concrete", STONE)
        kit.box((-0.95, 3.82, -0.13), (0.95, 3.96, 0.12), 0.015, 0)
        kit.box((-0.95, eave - 0.02, -0.1), (0.95, eave + 0.2, 0.03), 0.015, 0)
        kit.use("iron")
        kit.box((-0.07, eave + 0.75, -0.3), (0.07, eave + 0.95, 1.15), 0.01, 2)
        kit.beam((0.0, eave + 0.2, 0.02), (0.0, eave + 0.75, 0.75), 0.05, 0.05, 0.004)
        with kit.at(0.0, eave + 0.62, 1.0, roll=90):
            kit.turned([(0.0, -0.05), (0.13, -0.05), (0.11, 0.0), (0.13, 0.05), (0.0, 0.05)], 12)
        kit.rope([(0.0, eave + 0.55, 1.13), (0.0, 3.4, 1.13)], 0.014)
        kit.use("iron")
        kit.tube([(0.0, 3.4, 1.13), (0.0, 3.3, 1.13), (0.05, 3.22, 1.13), (0.03, 3.14, 1.13),
                  (-0.05, 3.16, 1.13)], 0.016, 5)
        # A round window under the ridge.
        top = eave + (ridge - eave) * 0.6
        with kit.at(0.0, top, 0.0, tilt=90):
            kit.use("concrete", STONE)
            kit.turned([(0.46, -0.03), (0.46, 0.05), (0.33, 0.05), (0.33, -0.02)], 16)
            kit.use("plain", (0.5, 0, 0), "lit")
            kit.disc(0.34, 0.0, 16)
        kit.use("plain", FRAME)
        kit.box((-0.33, top - 0.02, 0.0), (0.33, top + 0.02, 0.025), 0.0)
        kit.box((-0.02, top - 0.33, 0.0), (0.02, top + 0.33, 0.025), 0.0)
    for x in side:
        window(kit, x, 1.3, 1.0, 1.7, across=3, up=4, paint=(0.36, 0.4, 0.4), thin=0.03)
        if not with_sign:
            window(kit, x, 3.9, 0.9, eave - 4.1, across=3, up=3, paint=(0.36, 0.4, 0.4), thin=0.03,
                   stone=False)
    if with_sign:
        for x in side:
            sign(kit, x, 3.75, 1.9, eave - 3.85)
    # A lamp over the gate.
    with kit.at(0.0, 3.42, 0.05), kit.light(0.0):
        wall_lamp(kit)
    roof(kit, half, eave, ridge, 0.02, -depth)


def wall_lamp(kit):
    kit.use("iron", (0.75, 0.85, 0.82))
    kit.tube([(0, 0, 0), (0, 0.14, 0.12), (0, 0.16, 0.3), (0, 0.06, 0.42)], 0.014, 5)
    with kit.at(0.0, -0.07, 0.42):
        kit.use("steel", (0.2, 0.34, 0.32))
        kit.turned([(0.2, 0.0), (0.19, 0.02), (0.09, 0.08), (0.03, 0.15), (0.0, 0.16)], 10)
        kit.use("plain", (0.86, 0.86, 0.82))
        kit.turned([(0.05, 0.075), (0.2, 0.0)], 10)
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        kit.turned([(0.0, -0.06), (0.045, -0.035), (0.055, 0.01), (0.03, 0.07)], 8)


def hut(kit):
    """A small wooden house of the harbour men: boards in the colour of the
    place, a window with a shelf, a stove pipe."""
    w, d, low, high = 3.4, 2.3, 2.15, 2.75
    kit.density = 0.0
    kit.use("concrete", (0.75, 0.74, 0.7))
    for x in (-w / 2 + 0.2, 0.0, w / 2 - 0.2):
        for z in (0.0, -d + 0.2):
            kit.box((x - 0.15, -0.1, z - 0.2), (x + 0.15, 0.14, z), 0.02)
    kit.use("timber", (0.3, 0.27, 0.24))
    kit.box((-w / 2 + 0.03, 0.14, -d + 0.03), (w / 2 - 0.03, low + 0.1, -0.03), 0.0)
    count = 20
    for side in range(2):
        z = 0.0 if side == 0 else -d
        for i in range(count):
            a = -w / 2 + i * w / count
            b = a + w / count
            top = (high if side == 0 else low) + 0.02
            if side == 0 and -1.32 < (a + b) / 2 < -0.42:
                top_door = 2.08
                kit.use("timber", (0.92, 0.92, 0.88)).shade(0.05)
                kit.box((a, top_door, z - 0.02), (b - 0.004, top, z + 0.02), 0.004, 1)
                continue
            if side == 0 and 0.15 < (a + b) / 2 < 1.3:
                kit.use("timber", (1, 1, 1), "accent").shade(0.1)
                kit.box((a, 0.14, z - 0.02), (b - 0.004, 1.02, z + 0.02), 0.004, 1)
                kit.box((a, 1.92, z - 0.02), (b - 0.004, top, z + 0.02), 0.004, 1)
                continue
            kit.use("timber", (1, 1, 1), "accent").shade(0.1)
            kit.box((a, 0.12, z - 0.02), (b - 0.004, top, z + 0.02), 0.004, 1)
    for s in (-1, 1):
        rows = 14
        for i in range(rows):
            a = -d + i * d / rows
            b = a + d / rows
            top = low + (high - low) * ((a + b) / 2 + d) / d
            kit.use("timber", (1, 1, 1), "accent").shade(0.1)
            kit.box((s * w / 2 - 0.02, 0.12, a), (s * w / 2 + 0.02, top, b - 0.004), 0.004, 1)
    # Corner boards, door, window.
    kit.use("timber", (0.94, 0.93, 0.88))
    for sx in (-1, 1):
        kit.box((sx * w / 2 - 0.06, 0.12, -0.06), (sx * w / 2 + 0.035, high, 0.035), 0.008, 1)
        kit.box((sx * w / 2 - 0.035, 0.12, -d - 0.035), (sx * w / 2 + 0.035, low, -d + 0.06), 0.008, 1)
    for i in range(6):
        kit.use("timber", (0.42, 0.5, 0.48)).shade(0.08)
        kit.box((-1.29 + i * 0.14, 0.16, -0.02), (-1.154 + i * 0.14, 2.03, 0.02), 0.004, 1)
    kit.use("timber", (0.94, 0.93, 0.88))
    for a, b in (((-1.37, 0.14), (-1.29, 2.12)), ((-0.45, 0.14), (-0.37, 2.12)),
                 ((-1.42, 2.05), (-0.32, 2.15))):
        kit.box((*a, -0.02), (*b, 0.045), 0.006)
    kit.use("iron")
    kit.block((-0.55, 1.05, 0.04), (0.03, 0.16, 0.02), 0.004)
    kit.tube([(-0.55, 1.05, 0.05), (-0.55, 1.05, 0.09), (-0.67, 1.05, 0.09)], 0.01, 5)
    window(kit, 0.72, 1.02, 1.15, 0.9, z=0.0, across=3, up=2, stone=False)
    kit.use("timber", (0.94, 0.93, 0.88))
    kit.box((0.05, 0.95, 0.0), (1.4, 1.02, 0.16), 0.008, 0)
    kit.box((0.05, 1.92, 0.0), (1.4, 2.0, 0.06), 0.008, 0)
    # Felt on the roof, a stove pipe, a step.
    kit.use("rubber")
    kit.solid([(-w / 2 - 0.2, high + 0.1, 0.3), (w / 2 + 0.2, high + 0.1, 0.3),
               (w / 2 + 0.2, low - 0.02, -d - 0.2), (-w / 2 - 0.2, low - 0.02, -d - 0.2),
               (-w / 2 - 0.2, high + 0.17, 0.3), (w / 2 + 0.2, high + 0.17, 0.3),
               (w / 2 + 0.2, low + 0.05, -d - 0.2), (-w / 2 - 0.2, low + 0.05, -d - 0.2)],
              [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)],
              0.012, 0)
    kit.use("iron")
    with kit.at(1.05, low + 0.3, -1.3):
        kit.turned([(0.07, -0.1), (0.07, 1.0), (0.0, 1.0)], 9)
        kit.turned([(0.13, 1.08), (0.03, 1.2), (0.0, 1.2)], 9)
    kit.use("timber", (0.6, 0.55, 0.48))
    kit.box((-1.35, -0.05, 0.05), (-0.4, 0.13, 0.4), 0.012, 0)
    # A life belt, oars and a coil on the wall.
    kit.use("canvas", (0.88, 0.4, 0.18))
    with kit.at(1.55, 1.45, 0.04, tilt=90, scale=0.8):
        ring = [(math.sin(a) * 0.3, 0.05, math.cos(a) * 0.3)
                for a in np.linspace(0, 2 * math.pi, 17)[:-1]]
        for i in range(4):
            kit.use("canvas", (0.88, 0.4, 0.18) if i % 2 else (0.92, 0.91, 0.87))
            kit.tube([ring[(i * 4 + j) % 16] for j in range(5)], 0.065, 7, caps=False)


def house(walls, kit, wide, storeys, seed, detail=True, shop=False, depth=11.0, by="wall",
          roofed=True, density=6.0, brick=False):
    """A town house of plaster or brick with rows of windows and a saddle roof
    whose gable faces the street, or a flat top with a cornice."""
    rng = np.random.default_rng(seed)
    first, storey = 3.5, 2.95
    eave = first + (storeys - 1) * storey + 0.35
    bays = max(2, round(wide / 2.7))
    bay = wide / bays
    holes, panes = [], []
    door = int(rng.integers(0, bays))
    for b in range(bays):
        x = -wide / 2 + (b + 0.5) * bay
        if b == door:
            holes.append((x - 0.55, 0.0, x + 0.55, 2.7))
        else:
            w = min(bay - 0.7, 2.3) if shop else 1.15
            holes.append((x - w / 2, 0.75, x + w / 2, 2.8))
            panes.append((x, 0.75, w, 2.05, 3 if shop else 2, 2 if shop else 3))
        for s in range(1, storeys):
            y = first + (s - 1) * storey + 0.75
            holes.append((x - 0.55, y, x + 0.55, y + 1.75))
            panes.append((x, y, 1.1, 1.75, 2, 3))
    if roofed:
        rise = wide * 0.36
    else:
        rise = 0.0
    surface = walls if brick else kit
    tint = BRICK[int(rng.integers(0, 3))] if brick else (1, 1, 1)
    with surface.light(density):
        wall(surface, -wide / 2, wide / 2, 0.0, eave, holes, gable=rise,
             layer="brick" if brick else "plaster", by="own" if brick else by, paint=tint)
    with surface.light(1.6):
        for s, turn in ((1, 90), (-1, -90)):
            with surface.at(s * wide / 2, 0.0, -depth / 2, turn=turn):
                wall(surface, -depth / 2, depth / 2, 0.0, eave,
                     layer="brick" if brick else "plaster", by="own" if brick else by, paint=tint)
        with surface.at(0.0, 0.0, -depth, turn=180):
            wall(surface, -wide / 2, wide / 2, 0.0, eave, gable=rise,
                 layer="brick" if brick else "plaster", by="own" if brick else by, paint=tint)
    for x, y, w, h, across, up in panes:
        window(kit, x, y, w, h, across=across, up=up, plain=not detail)
    with kit.light(0.0):
        x = -wide / 2 + (door + 0.5) * bay
        tone = [(0.3, 0.38, 0.36), (0.42, 0.24, 0.2), (0.28, 0.32, 0.42)][int(rng.integers(0, 3))]
        kit.use("timber", tone)
        kit.box((x - 0.55, 0.05, -0.16), (x + 0.55, 2.15, -0.1), 0.0, 1)
        pane(kit, x - 0.5, 2.2, x + 0.5, 2.65, -0.12)
        kit.use("concrete", STONE)
        kit.box((x - 0.75, 0.0, -0.1), (x + 0.75, 0.12, 0.35), 0.015, 0)
        kit.box((-wide / 2 - 0.02, 0.0, -0.02), (x - 0.56, 0.5, 0.05), 0.0, 0)
        kit.box((x + 0.56, 0.0, -0.02), (wide / 2 + 0.02, 0.5, 0.05), 0.0, 0)
        kit.box((-wide / 2 - 0.04, first - 0.42, -0.02), (wide / 2 + 0.04, first - 0.2, 0.09),
                0.0 if not detail else 0.02, 0)
        if not roofed:
            kit.box((-wide / 2 - 0.12, eave - 0.12, -0.3), (wide / 2 + 0.12, eave + 0.18, 0.22),
                    0.0 if not detail else 0.03, 0)
            kit.use("slates", (0.8, 0.8, 0.8))
            kit.box((-wide / 2, eave, -depth), (wide / 2, eave + 0.06, -0.28), 0.0, 0)
        # Chimneys.
        for s in range(int(rng.integers(1, 3))):
            cx = float(rng.uniform(-0.3, 0.3)) * wide
            cz = -depth * float(rng.uniform(0.3, 0.75))
            top = eave + rise * (1 - abs(cx) / (wide / 2)) + 0.95
            walls.density = 0.0
            walls.use("brick", BRICK[1])
            walls.box((cx - 0.34, eave - 0.2, cz - 0.3), (cx + 0.34, top, cz + 0.3), 0.0, 1)
            kit.use("concrete", STONE)
            kit.box((cx - 0.4, top, cz - 0.36), (cx + 0.4, top + 0.1, cz + 0.36), 0.0)
            kit.use("plain", (0.68, 0.38, 0.27))
            for k in (-0.16, 0.16):
                with kit.at(cx + k, top + 0.1, cz):
                    kit.turned([(0.1, 0.0), (0.08, 0.32), (0.0, 0.32)], 6)
    if roofed:
        roof(kit, wide / 2, eave, eave + rise, 0.0, -depth, over=0.22, density=2.0,
             paint=SLATE if rng.random() < 0.5 else TILE)


def shed(walls, kit, wide, eave, rise, depth, seed, layer="sheet", paint=(1, 1, 1), by="own",
         gates=1, density=3.0):
    """A plain shed: folded sheet, boards or brick, with a wide gate."""
    rng = np.random.default_rng(seed)
    surface = walls if layer == "brick" else kit
    high = min(eave - 0.4, 4.2)
    holes = []
    for g in range(gates):
        x = wide * ((g + 0.5) / gates - 0.5)
        holes.append((x - 1.9, 0.0, x + 1.9, high))
    windows = []
    if gates == 1 and wide > 9:
        for x in (-wide / 2 + 1.7, wide / 2 - 1.7):
            holes.append((x - 0.8, 1.5, x + 0.8, 2.9))
            windows.append(x)
    with surface.light(density):
        wall(surface, -wide / 2, wide / 2, 0.0, eave, holes, gable=rise, layer=layer, paint=paint, by=by)
    with surface.light(1.0):
        for s, turn in ((1, 90), (-1, -90)):
            with surface.at(s * wide / 2, 0.0, -depth / 2, turn=turn):
                wall(surface, -depth / 2, depth / 2, 0.0, eave, layer=layer, paint=paint, by=by)
    for x in windows:
        window(kit, x, 1.5, 1.6, 1.4, across=3, up=2, plain=True, stone=False)
    with kit.light(0.0):
        for g in range(gates):
            x = wide * ((g + 0.5) / gates - 0.5)
            if rng.random() < 0.3:
                room(kit, x - 2.6, x + 2.6, high + 0.1, 5.5)
                kit.use("timber", (0.5, 0.42, 0.34))
                for k in range(4):
                    kit.box((x - 1.6 + k * 0.7, 0.0, -1.8), (x - 1.0 + k * 0.7, 0.9, -1.2), 0.0)
            else:
                tone = [(0.4, 0.5, 0.5), (0.55, 0.3, 0.24), (0.62, 0.6, 0.52),
                        (0.3, 0.38, 0.47)][int(rng.integers(0, 4))]
                kit.use("sheet", tone)
                kit.box((x - 1.9, 0.02, -0.16), (x + 1.9, high, -0.1), 0.0, 1)
                kit.use("steel", tuple(c * 0.8 for c in tone))
                kit.box((x - 0.03, 0.02, -0.1), (x + 0.03, high, -0.07), 0.0, 1)
    roof(kit, wide / 2, eave, eave + rise, 0.0, -depth, over=0.3, density=1.2,
         layer="sheet" if layer == "sheet" else "slates",
         paint=(0.8, 0.82, 0.82) if layer == "sheet" else SLATE)


def lattice(kit, start, end, wide, high, bays, thick=0.09, taper=0.35):
    """A girder of four bars held together by struts, as cranes have."""
    start, end = np.asarray(start, dtype=float), np.asarray(end, dtype=float)
    along = (end - start) / np.linalg.norm(end - start)
    side = np.cross(along, (0.0, 1.0, 0.0))
    side /= np.linalg.norm(side)
    up = np.cross(side, along)

    def corner(t, a, b):
        k = 1.0 - (1.0 - taper) * t
        return start + (end - start) * t + side * a * wide * 0.5 * k + up * b * high * 0.5 * k

    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for a, b in corners:
        kit.beam(corner(0, a, b), corner(1, a, b), thick, thick, 0.0)
    for i in range(bays):
        t0, t1 = i / bays, (i + 1) / bays
        for k in range(4):
            p, q = corners[k], corners[(k + 1) % 4]
            if i % 2:
                p, q = q, p
            kit.beam(corner(t0, *p), corner(t1, *q), thick * 0.55, thick * 0.55, 0.0)
            kit.beam(corner(t1, *p), corner(t1, *q), thick * 0.5, thick * 0.5, 0.0)


def crane(kit, gauge=3.9, simple=False):
    """A crane of the docks: a portal on rails, a house that turns, a jib. The
    rails run along x; the jib reaches over negative z."""
    paint, by = (1.0, 1.0, 1.0), "third"
    g = gauge / 2
    kit.density = 0.0
    top = 5.6
    for sx in (-1, 1):
        for sz in (-1, 1):
            kit.use("steel", paint, by)
            foot, head = (sx * 2.3, 0.62, sz * g), (sx * 1.45, top, sz * 1.2)
            kit.beam(foot, head, 0.34, 0.34, 0.02)
            kit.use("steel", (0.32, 0.34, 0.36))
            kit.box((sx * 2.3 - 0.55, 0.3, sz * g - 0.17), (sx * 2.3 + 0.55, 0.66, sz * g + 0.17), 0.03, 0)
            if not simple:
                for k in (-0.32, 0.32):
                    with kit.at(sx * 2.3 + k, 0.2, sz * g, tilt=90):
                        kit.use("iron")
                        kit.turned([(0.0, -0.07), (0.2, -0.07), (0.23, -0.05), (0.2, 0.05), (0.0, 0.07)], 12)
    kit.use("steel", paint, by)
    for sz in (-1, 1):
        kit.beam((-2.3, 1.0, sz * g), (2.3, 1.0, sz * g), 0.2, 0.26, 0.015)
        kit.beam((-2.1, 1.1, sz * g), (1.5, top - 0.4, sz * 1.25), 0.11, 0.11, 0.0)
    for sx in (-1, 1):
        kit.beam((sx * 1.6, 4.4, -1.35), (sx * 1.6, 4.4, 1.35), 0.2, 0.24, 0.015)
    kit.box((-1.8, top - 0.12, -1.6), (1.8, top + 0.22, 1.6), 0.03, 0)
    kit.use("iron")
    with kit.at(0.0, top + 0.2, 0.0):
        kit.turned([(1.15, 0.0), (1.15, 0.14), (1.0, 0.16), (1.0, 0.3), (0.0, 0.3)], 18)
    if not simple:
        # A ladder up one leg and a railing around the top.
        kit.use("steel", (0.85, 0.72, 0.25))
        for s in (-0.18, 0.18):
            kit.tube([(2.42 + 0.0, 0.7, g + s), (1.75, top + 0.2, 1.2 + s)], 0.018, 5)
        for i in range(16):
            t = (i + 0.5) / 16
            x, y = 2.42 + (1.75 - 2.42) * t, 0.7 + (top - 0.5) * t
            z = g + (1.2 - g) * t
            kit.tube([(x, y, z - 0.18), (x, y, z + 0.18)], 0.012, 4)
        for y in (0.6, 1.05):
            kit.tube([(-1.75, top + y, -1.55), (1.75, top + y, -1.55), (1.75, top + y, 1.55),
                      (-1.75, top + y, 1.55)], 0.018, 5, closed=True)
        for x in (-1.75, 0.0, 1.75):
            for z in (-1.55, 1.55):
                kit.tube([(x, top + 0.2, z), (x, top + 1.05, z)], 0.018, 5)
    base = top + 0.5
    with kit.at(0.0, base, 0.0, turn=-28):
        kit.use("steel", paint, by)
        kit.box((-1.1, 0.0, -1.0), (1.1, 0.2, 2.6), 0.03, 2)
        kit.box((-1.0, 0.2, 0.2), (1.0, 2.1, 2.5), 0.05, 1)
        kit.use("concrete", (0.7, 0.7, 0.68))
        kit.box((-1.0, 0.2, 2.5), (1.0, 1.3, 3.2), 0.05, 0)
        kit.use("sheet", (0.62, 0.64, 0.64))
        kit.solid([(-1.12, 2.1, 0.05), (1.12, 2.1, 0.05), (1.12, 2.1, 2.62), (-1.12, 2.1, 2.62),
                   (-1.12, 2.35, 0.05), (1.12, 2.35, 0.05), (1.12, 2.2, 2.62), (-1.12, 2.2, 2.62)],
                  [(3, 2, 1, 0), (4, 7, 6, 5), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)],
                  0.02, 0)
        # The driver sits at the side, behind glass.
        kit.use("steel", (0.9, 0.89, 0.84))
        kit.box((1.0, 0.1, -1.2), (2.0, 0.85, 0.2), 0.03, 1)
        kit.box((0.95, 1.85, -1.25), (2.05, 1.97, 0.25), 0.02, 0)
        for x in (1.03, 1.97):
            for z in (-1.17, 0.17):
                kit.box((x - 0.03, 0.85, z - 0.03), (x + 0.03, 1.85, z + 0.03), 0.005, 1)
        kit.use("plain", (0.4, 0, 0), "glass")
        kit.box((1.03, 0.85, -1.17), (1.97, 1.85, 0.17), 0.0)
        kit.use("steel", paint, by)
        lattice(kit, (0.0, 0.7, -0.6), (0.0, 9.6, -8.6), 1.3, 0.9, 9, 0.1)
        lattice(kit, (0.0, 2.2, 1.3), (0.0, 5.0, 0.9), 1.0, 0.8, 2, 0.09, 0.4)
        tip = np.array((0.0, 9.6, -8.6))
        kit.use("iron", (0.7, 0.7, 0.7))
        with kit.at(*tip, roll=90):
            kit.turned([(0.0, -0.09), (0.32, -0.09), (0.27, 0.0), (0.32, 0.09), (0.0, 0.09)], 14)
        for x in (-0.12, 0.12):
            kit.tube([(x, 5.0, 0.9), tuple(tip + (x, 0.3, 0.0))], 0.022, 4, caps=False)
            kit.tube([(x, 1.7, 1.2), (x, 5.0, 0.9)], 0.022, 4, caps=False)
        hook = -4.2
        kit.tube([tuple(tip + (0.0, 0.0, -0.32)), (0.0, hook, tip[2] - 0.32)], 0.02, 4, caps=False)
        kit.use("steel", (0.85, 0.72, 0.25))
        kit.block((0.0, hook, tip[2] - 0.32), (0.18, 0.42, 0.34), 0.04, 1)
        kit.use("iron")
        h = tip[2] - 0.32
        kit.tube([(0, hook - 0.2, h), (0, hook - 0.36, h), (0, hook - 0.46, h + 0.1),
                  (0, hook - 0.58, h + 0.02), (0, hook - 0.52, h - 0.12)], 0.035, 6)


def bench(kit):
    """An iron bench with wooden slats. Whoever sits on it looks along z."""
    kit.density = 0.0
    for s in (-0.72, 0.72):
        kit.use("iron", (0.8, 0.85, 0.82))
        kit.tube([(s, 0.0, 0.2), (s, 0.06, 0.2), (s, 0.4, 0.17), (s, 0.43, 0.1), (s, 0.42, -0.2),
                  (s, 0.5, -0.27), (s, 0.86, -0.35)], 0.022, 6)
        kit.tube([(s, 0.0, -0.32), (s, 0.2, -0.25), (s, 0.42, -0.2)], 0.022, 6)
        kit.tube([(s, 0.62, -0.29), (s, 0.64, -0.05), (s, 0.6, 0.1), (s, 0.43, 0.14)], 0.016, 6)
    for i in range(5):
        kit.use("timber", (0.8, 0.62, 0.44)).shade(0.08)
        kit.block((0.0, 0.455, 0.17 - i * 0.085), (1.75, 0.03, 0.07), 0.008, 0)
    for i in range(3):
        kit.use("timber", (0.8, 0.62, 0.44)).shade(0.08)
        with kit.at(0.0, 0.57 + i * 0.105, -0.27 - i * 0.022, tilt=-12):
            kit.block((0.0, 0.0, 0.0), (1.75, 0.08, 0.026), 0.008, 0)


def spire(walls, kit, high=27.0):
    """The tower of a church far away."""
    walls.density = 1.0
    kit.density = 0.0
    for turn in (0, 90, 180, 270):
        with walls.at(turn=turn):
            wall(walls, -2.4, 2.4, 0.0, high * 0.6, z=2.4)
        with kit.at(turn=turn):
            kit.use("slates", (0.7, 0.85, 0.8))
            kit.add([(-2.7, high * 0.6, 2.7), (2.7, high * 0.6, 2.7), (0.0, high, 0.0)], [[0, 1, 2]],
                    [(0, 0), (5.4, 0), (2.7, high * 0.4)])
            pane(kit, -0.45, high * 0.44, 0.45, high * 0.52, 2.42, "glass")
            kit.use("concrete", STONE)
            kit.box((-2.6, high * 0.4, 2.3), (2.6, high * 0.41, 2.55), 0.0)
