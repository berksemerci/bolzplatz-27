# SPDX-License-Identifier: GPL-2.0-or-later
"""The houses along the canal: narrow fronts wall to wall, each with a gable
of its own kind. Imported by together.py.

As in the harbour a house is written into two kits at once, `walls` for brick
and `kit` for everything else. It stands with the middle of its front on the
origin and faces positive z.
"""
import math

import numpy as np

import buildings as b

WHITE = (0.93, 0.91, 0.85)
BOTTLE = (0.24, 0.38, 0.31)
OXBLOOD = (0.45, 0.19, 0.16)
NIGHT = (0.24, 0.32, 0.43)
DOORS = [BOTTLE, OXBLOOD, NIGHT, (0.55, 0.4, 0.26)]
GOLD = 2.39996


def outline(kind, half, rise, near=True):
    """The top of a front from its right end to its left, y from the eave."""
    turns = 1.0 if near else 0.5
    if kind == "step":
        count, neck = 4, 0.62
        right = []
        for i in range(count):
            x = half + (neck - half) * i / (count - 1)
            right += [(x, rise * i / count), (x, rise * (i + 1) / count)]
    elif kind == "neck":
        neck = half * 0.42
        right = [(half, 0.0), (half, 0.4)]
        right += [(neck + (half - neck) * (1 - math.sin(t)), 0.4 + rise * 0.52 * (1 - math.cos(t)))
                  for t in np.linspace(0.15, math.pi / 2, round(7 * turns))]
        right += [(neck, rise * 0.8), (neck + 0.16, rise * 0.8), (neck + 0.16, rise * 0.85),
                  (0.0, rise)]
        return right + [(-x, y) for x, y in right[-2::-1]]
    elif kind == "bell":
        right = [(half, 0.0), (half, 0.3)]
        right += [(half * (0.3 + 0.7 * (0.5 + 0.5 * math.cos(math.pi * t)) ** 0.8), 0.3 + rise * 0.72 * t)
                  for t in np.linspace(0.1, 1.0, round(8 * turns))]
        right += [(half * 0.3 * math.cos(a), 0.3 + rise * 0.72 + (rise * 0.28 - 0.3) * math.sin(a))
                  for a in np.linspace(0.3, math.pi / 2, 1 + round(4 * turns))]
        return right + [(-x, y) for x, y in right[-2::-1]]
    else:
        right = [(half, 0.0), (half, 0.25), (0.42, rise - 0.55), (0.42, rise)]
    return right + [(-x, y) for x, y in right[::-1]]


def _box(kit, x0, y0, z0, x1, y1, z1, edge=0.0, grain=None):
    kit.box((x0, y0, z0), (x1, y1, z1), edge, grain)


def blooms(kit, wide=0.9, count=13, box=(0.42, 0.3, 0.24)):
    """Flowers in a box in front of a window, or on a boat."""
    if box is not None:
        kit.use("timber", box)
        _box(kit, -wide / 2, 0.0, -0.09, wide / 2, 0.17, 0.09)
    tones = [(0.86, 0.26, 0.28), (0.95, 0.93, 0.9), (0.9, 0.5, 0.64), (0.95, 0.72, 0.24)]
    first = int(kit.rng.integers(0, 4))
    for i in range(count):
        flower = i % 3 != 0
        r = kit.between(0.05, 0.085) * (0.8 if flower else 1.25)
        if flower:
            kit.use("plain", tones[(first + (i % 2)) % 4]).shade(0.1)
        else:
            kit.use("moss", (0.95, 1.0, 0.9))
        x = (i + 0.5) / count * wide - wide / 2
        with kit.at(x, 0.2 + kit.between(0.0, 0.1) + (0.05 if flower else 0.0), kit.between(-0.06, 0.09),
                    turn=kit.between(0, 90)):
            kit.turned([(0.0, -r), (r, 0.0), (0.0, r * 0.8)], 5)


def _flat(kit, x0, y0, x1, y1, z):
    """A rectangle that looks forward."""
    kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
            [(y0, -x0), (y0, -x1), (y1, -x1), (y1, -x0)])


def shutters(kit, x, y, wide, high, paint, by, near=True):
    """Two leaves folded back beside a window."""
    leaf = wide * 0.46
    for s in (-1, 1):
        a = x + s * (wide / 2 + 0.05 + leaf / 2)
        if not near:
            kit.use("plain", paint, by).shade(0.06)
            _flat(kit, a - leaf / 2, y, a + leaf / 2, y + high, 0.04)
            continue
        kit.use("plain", paint, by).shade(0.06)
        _box(kit, a - leaf / 2, y, 0.015, a + leaf / 2, y + high, 0.05, 0.0, 1)
        kit.use("plain", tuple(c * 0.86 for c in paint), by)
        for low, top in ((0.08, 0.46), (0.54, 0.92)):
            _box(kit, a - leaf / 2 + 0.06, y + high * low, 0.05, a + leaf / 2 - 0.06, y + high * top, 0.062, 0.0, 1)


def awning(kit, x0, x1, y=2.95, out=1.25, drop=0.55, by="accent"):
    """Striped canvas over the window of a shop."""
    count = max(5, round((x1 - x0) / 0.34)) | 1
    step = (x1 - x0) / count
    for i in range(count):
        a, c = x0 + i * step, x0 + (i + 1) * step
        kit.use("canvas", (1.0, 1.0, 1.0) if i % 2 == 0 else WHITE, by if i % 2 == 0 else "own")
        rows = [[(a, y - drop - 0.2, out), (c, y - drop - 0.2, out)], [(a, y - drop, out), (c, y - drop, out)],
                [(a, y - drop * 0.42, out * 0.5), (c, y - drop * 0.42, out * 0.5)], [(a, y, 0.03), (c, y, 0.03)]]
        kit.surface(rows)
        kit.surface([[(q[0], q[1] - 0.012, q[2] - 0.012) for q in row] for row in rows], flip=True)
    kit.use("iron")
    for x in (x0 + 0.03, x1 - 0.03):
        kit.tube([(x, y - drop - 0.02, out - 0.02), (x, y - drop * 1.2, 0.02)], 0.014, 4)


def hanging_sign(kit, x, y, what):
    """A sign on an iron arm that shows what is sold, without a word."""
    with kit.at(x, y, 0.0):
        kit.use("iron")
        kit.tube([(0, 0.42, 0.0), (0, 0.44, 0.9)], 0.018, 5)
        kit.tube([(0, 0.05, 0.02), (0, 0.18, 0.35), (0, 0.42, 0.5)], 0.011, 4)
        for z in (0.38, 0.72):
            kit.tube([(0, 0.43, z), (0, 0.33, z)], 0.006, 3)
        with kit.at(0.0, 0.02, 0.55, turn=90):
            with kit.at(tilt=90):
                kit.use("timber", (1, 1, 1), "accent")
                kit.turned([(0.0, -0.03), (0.32, -0.03), (0.32, 0.03), (0.0, 0.03)], 18)
                kit.use("plain", WHITE)
                kit.turned([(0.27, 0.031), (0.0, 0.033)], 18)
                kit.turned([(0.0, -0.033), (0.27, -0.031)], 18)
            for s in (-1, 1):
                z0, z1 = sorted((s * 0.032, s * 0.044))
                kit.use("plain", (0.25, 0.2, 0.17))
                if what == "cup":
                    _box(kit, -0.13, -0.11, z0, 0.08, 0.07, z1)
                    _box(kit, 0.08, -0.05, z0, 0.15, -0.02, z1)
                    _box(kit, 0.08, 0.03, z0, 0.15, 0.055, z1)
                    _box(kit, 0.13, -0.05, z0, 0.155, 0.055, z1)
                    _box(kit, -0.18, -0.16, z0, 0.14, -0.13, z1)
                elif what == "bread":
                    for k in range(3):
                        with kit.at(-0.11 + k * 0.11, 0.0, 0.0, roll=-24):
                            _box(kit, -0.035, -0.14, z0, 0.035, 0.14, z1)
                else:
                    _box(kit, -0.15, -0.13, z0, -0.01, 0.12, z1)
                    _box(kit, 0.01, -0.13, z0, 0.15, 0.12, z1)


def _door(kit, x, high, tone, lamp, near):
    """A panelled door up three steps, with a light above and a rail."""
    b.dark(kit, x - 0.6, 0.0, x + 0.6, high, -0.155)
    if not near:
        kit.use("timber", tone)
        _flat(kit, x - 0.52, 0.42, x + 0.52, 2.5, -0.1)
        b.pane(kit, x - 0.52, 2.58, x + 0.52, high, -0.12)
        kit.use("concrete", b.STONE)
        _box(kit, x - 0.72, 0.0, -0.12, x + 0.72, 0.42, 0.6)
        return
    kit.use("timber", tone)
    _box(kit, x - 0.52, 0.42, -0.14, x + 0.52, 2.5, -0.09, 0.0, 1)
    kit.use("timber", tuple(min(c * 1.35, 1.0) for c in tone))
    for s in (-1, 1):
        for low, top in ((0.58, 1.2), (1.36, 2.36)):
            _box(kit, x + s * 0.25 - 0.17, low, -0.09, x + s * 0.25 + 0.17, top, -0.074, 0.0, 1)
    kit.use("plain", WHITE)
    _box(kit, x - 0.6, 0.42, -0.14, x - 0.52, high, -0.05)
    _box(kit, x + 0.52, 0.42, -0.14, x + 0.6, high, -0.05)
    _box(kit, x - 0.52, 2.5, -0.14, x + 0.52, 2.58, -0.05)
    b.pane(kit, x - 0.52, 2.58, x + 0.52, high, -0.12)
    kit.use("plain", (0.85, 0.68, 0.32))
    with kit.at(x + 0.4, 1.4, -0.07):
        kit.turned([(0.0, -0.035), (0.035, 0.0), (0.0, 0.035)], 7)
    for i in range(3):
        kit.use("concrete", b.STONE)
        _box(kit, x - 0.72, i * 0.14, -0.12, x + 0.72, (i + 1) * 0.14, 0.95 - i * 0.3, 0.015, 0)
    kit.use("iron")
    for s in (-1, 1):
        a = x + s * 0.68
        kit.tube([(a, 0.14, 0.86), (a, 1.1, 0.86), (a, 1.36, 0.1), (a, 1.36, 0.0)], 0.016, 5)
        kit.tube([(a, 0.42, 0.36), (a, 1.27, 0.36)], 0.011, 4)
    if lamp:
        with kit.at(x + 0.95, 2.45, 0.02):
            b.wall_lamp(kit)


def _anchors(kit, half, y, rng):
    """The iron ends of the beams that hold a front."""
    kit.use("iron", (0.6, 0.6, 0.6))
    count = max(2, round(half * 2 / 2.2))
    for i in range(count):
        x = -half + 0.32 + i * (2 * half - 0.64) / (count - 1)
        _box(kit, x - 0.022, y - 0.2, 0.0, x + 0.022, y + 0.2, 0.03)
        _box(kit, x - 0.1, y - 0.02, 0.0, x + 0.1, y + 0.02, 0.028)


def _gable(surface, kit, kind, half, eave, rise, look, near, density, seed):
    top = [(x, eave + y) for x, y in outline(kind, half, rise, near)]
    layer, by, paint = look
    with surface.light(density):
        surface.use(layer, paint, by)
        surface.prism(top, -0.34, 0.0, 0.0, 0)
    with kit.light(0.0):
        kit.use("concrete", (0.86, 0.84, 0.78))
        for p, q in zip(top, top[1:]):
            if abs(p[0] - q[0]) < 0.02 and kind == "step":
                continue
            kit.beam((*p, -0.17), (*q, -0.17), 0.44, 0.1, 0.0)
        if not near:
            b.window(kit, 0.0, eave + 0.35, 0.9, min(1.3, rise * 0.42), z=0.03, stone=False, plain=True, up=2)
            return
        if kind == "neck":
            # Scrolls that lean on the neck, and a shell of stone on top.
            for s in (-1, 1):
                path = [(s * half * (0.94 - 0.44 * math.sin(t)), eave + 0.55 + rise * 0.46 * (1 - math.cos(t)), 0.03)
                        for t in np.linspace(0.2, math.pi / 2, 8)]
                kit.tube(path, np.linspace(0.12, 0.05, 8), 6)
        if kind in ("neck", "bell"):
            with kit.at(0.0, eave + rise, -0.17):
                kit.turned([(0.1, 0.0), (0.13, 0.06), (0.05, 0.14), (0.14, 0.27), (0.1, 0.4), (0.0, 0.47)], 9)
        elif kind == "step":
            for i, (x, y) in enumerate(top[1:-1:2]):
                if i % 2 == 1:
                    with kit.at(x * 0.93, y + 0.05, -0.17):
                        kit.turned([(0.09, 0.0), (0.06, 0.1), (0.11, 0.2), (0.0, 0.34)], 7)
        # A door to the loft and the beam that lifted goods to it.
        y = eave + 0.35
        if kind == "bell":
            b.window(kit, 0.0, y, 0.9, min(1.3, rise * 0.42), z=0.03, stone=False)
        else:
            tone = DOORS[seed % 4]
            kit.use("plain", WHITE)
            _box(kit, -0.52, y - 0.07, 0.0, 0.52, y + 1.37, 0.03)
            for i in range(6):
                kit.use("timber", tone).shade(0.08)
                _box(kit, -0.45 + i * 0.15, y, 0.02, -0.305 + i * 0.15, y + 1.3, 0.045, 0.0, 1)
            kit.use("timber", (0.4, 0.34, 0.28))
            up = min(y + 1.72, eave + rise - 0.35)
            _box(kit, -0.07, up, -0.2, 0.07, up + 0.18, 0.95, 0.01, 2)
            kit.use("iron")
            kit.tube([(0, up, 0.84), (0, up - 0.16, 0.84), (0.05, up - 0.24, 0.84), (0, up - 0.31, 0.84),
                      (-0.05, up - 0.26, 0.84)], 0.014, 5)


def _cornice(kit, half, eave, near):
    """A cornice of painted wood on brackets."""
    kit.use("plain", WHITE)
    _box(kit, -half - 0.03, eave - 0.55, 0.0, half + 0.03, eave - 0.1, 0.07)
    _box(kit, -half - 0.1, eave - 0.1, -0.3, half + 0.1, eave + 0.02, 0.38, 0.02 if near else 0.0, 0)
    _box(kit, -half - 0.14, eave + 0.02, -0.3, half + 0.14, eave + 0.13, 0.46, 0.02 if near else 0.0, 0)
    if near:
        count = max(4, round(half * 2 / 0.85))
        for i in range(count):
            x = -half + 0.12 + i * (2 * half - 0.24) / (count - 1)
            _box(kit, x - 0.06, eave - 0.42, 0.06, x + 0.06, eave - 0.1, 0.3, 0.012, 1)


def _mansard(kit, half, eave, deep, tint, near, bays):
    """A steep roof behind a cornice, with small windows in it."""
    high, back = 2.3, 1.15
    with kit.light(3.0):
        kit.use("slates", tint)
        kit.surface([[(-half, eave, -0.1), (half, eave, -0.1)], [(-half, eave + high, -back),
                                                                 (half, eave + high, -back)]])
        kit.surface([[(-half, eave + high, -back), (half, eave + high, -back)],
                     [(-half, eave + high + 0.5, -deep * 0.5), (half, eave + high + 0.5, -deep * 0.5)]])
        kit.surface([[(half, eave, -deep), (-half, eave, -deep)],
                     [(half, eave + high + 0.5, -deep * 0.5), (-half, eave + high + 0.5, -deep * 0.5)]])
        for s in (-1, 1):
            side = [(s * half, eave, -0.1), (s * half, eave, -deep), (s * half, eave + high + 0.5, -deep * 0.5),
                    (s * half, eave + high, -back)]
            kit.add(side if s > 0 else side[::-1], [[0, 1, 2, 3]], [(0, 0), (deep, 0), (deep / 2, high), (1, high)])
    with kit.light(0.0):
        for i in range(max(1, bays - 1)):
            x = (i - (max(1, bays - 1) - 1) / 2) * 2.1
            kit.use("plain", WHITE)
            _box(kit, x - 0.62, eave + 0.35, -1.6, x + 0.62, eave + 1.95, -0.16)
            kit.solid([(x - 0.78, eave + 1.95, -0.05), (x + 0.78, eave + 1.95, -0.05), (x, eave + 2.38, -0.05),
                       (x - 0.78, eave + 1.95, -1.9), (x + 0.78, eave + 1.95, -1.9), (x, eave + 2.38, -1.9)],
                      [[0, 1, 2], [5, 4, 3], [1, 0, 3, 4], [2, 1, 4, 5], [0, 2, 5, 3]], 0.0)
            b.window(kit, x, eave + 0.5, 0.95, 1.3, z=-0.13, stone=False, plain=not near)


def canal_house(walls, kit, wide, storeys, seed, kind="step", look=("brick", "own", b.BRICK[0]), shop=None,
                near=True, shutter=None, flowers=False, density=8.0, deep=10.0, lamp=False,
                hidden=False, ends=(), flat=False):
    """`kind`: step, neck, bell, spout or cornice. `shop`: cup, bread, book or
    None. `near`: with everything one sees from across the canal. `hidden`:
    other houses stand in front of its two lower floors. `ends`: the sides
    (-1 or 1) no other house leans on, which have windows too.
    `flat`: the frames of its windows are."""
    rng = np.random.default_rng(seed)
    half = wide / 2
    heights = [3.45] + [2.95, 2.75, 2.5, 2.4][:storeys - 1]
    eave = sum(heights) + 0.2
    bays = 2 if wide < 5.6 else 3
    bay = wide / bays
    layer, by, paint = look
    surface = walls if layer == "brick" else kit
    holes, panes = [], []
    door = int(rng.integers(0, 2)) * (bays - 1)
    door_x = -half + (door + 0.5) * bay
    holes.append((door_x - 0.6, 0.0, door_x + 0.6, 3.0))
    if shop:
        a, c = (-half + bay + 0.1, half - 0.4) if door == 0 else (-half + 0.4, half - bay - 0.1)
        holes.append((a, 0.45, c, 2.75))
    else:
        for i in range(bays):
            if i != door:
                x = -half + (i + 0.5) * bay
                holes.append((x - 0.58, 0.95, x + 0.58, 3.0))
                panes.append((x, 0.95, 1.16, 2.05, False))
    y = heights[0]
    for high in heights[1:]:
        for i in range(bays):
            x = -half + (i + 0.5) * bay
            holes.append((x - 0.54, y + 0.55, x + 0.54, y + high - 0.4))
            panes.append((x, y + 0.55, 1.08, high - 0.95, True))
        y += high
    if hidden:
        low = heights[0] + heights[1]
        holes = [hole for hole in holes if hole[1] > low]
        panes = [one for one in panes if one[1] > low]
    with surface.light(density):
        b.wall(surface, -half, half, 0.0, eave, holes, layer=layer, by=by, paint=paint)
    with surface.light(1.0):
        for s, turn in ((1, 90), (-1, -90)):
            openings = []
            if s in ends:
                y = 0.2
                for high in heights:
                    openings += [(x - 0.5, y + 0.75, x + 0.5,
                                  y + high - 0.55) for x in (-deep * 0.3, 0.0, deep * 0.3)]
                    y += high
            fine = max(1.0, density * 0.6) if openings else 1.0
            with surface.at(s * half, 0.0, -deep / 2, turn=turn), surface.light(fine):
                b.wall(surface, -deep / 2, deep / 2, 0.0, eave, openings, layer=layer, by=by, paint=paint)
            with kit.at(s * half, 0.0, -deep / 2, turn=turn):
                for x0, y0, x1, y1 in openings:
                    b.window(kit, (x0 + x1) / 2, y0, x1 - x0, y1 - y0, across=2, up=2, paint=WHITE,
                             plain=flat or not near, sharp=True)
        with surface.at(0.0, 0.0, -deep, turn=180):
            b.wall(surface, -half, half, 0.0, eave, gable=0.0 if kind == "cornice" else wide * 0.5,
                   layer=layer, by=by, paint=paint)
    for x, low, w, h, above in panes:
        b.window(kit, x, low, w, h, across=2, up=3 if h > 1.7 and near else 2, paint=WHITE, plain=flat or not near,
                 sharp=True)
        if above and shutter is not None:
            with kit.light(0.0):
                shutters(kit, x, low, w, h, *shutter, near=near)
        if flowers and near and rng.random() < 0.6:
            with kit.at(x, low - 0.02, 0.17), kit.light(0.0):
                blooms(kit, w * 0.95)
    with kit.light(0.0):
        tone = DOORS[int(rng.integers(0, 4))]
        if not hidden:
            _door(kit, door_x, 3.0, tone, lamp or shop is not None, near)
        kit.use("concrete", b.STONE)
        for a, c in ((-half, door_x - 0.72), (door_x + 0.72, half)):
            if c - a > 0.1:
                _box(kit, a, 0.0, -0.02, c, 0.4, 0.06, 0.015 if near else 0.0, 0)
        kit.use("concrete", (0.86, 0.84, 0.78))
        y = heights[0]
        for high in heights[1:]:
            _box(kit, -half, y - 0.1, 0.0, half, y + 0.04, 0.05)
            if near and layer == "brick":
                _anchors(kit, half, y + 0.3, rng)
            y += high
        if shop:
            _shop(kit, a=holes[1][0], c=holes[1][2], tone=tone, what=shop, near=near, half=half, door=door)
        if near:
            # The pipe from the gutter, between this house and the next.
            kit.use("steel", (0.36, 0.38, 0.37))
            x = half - 0.02
            kit.tube([(x, eave - 0.1, 0.08), (x, 0.3, 0.08), (x, 0.15, 0.2)], 0.045, 6)
    tint = [b.SLATE, b.TILE, (0.94, 0.55, 0.42)][int(rng.integers(0, 3))]
    if kind == "cornice":
        with kit.light(0.0):
            _cornice(kit, half, eave, near)
        _mansard(kit, half, eave, deep, tint, near, bays)
        ridge = eave + 2.7
    else:
        rise = wide * {"step": 0.62, "neck": 0.62, "bell": 0.6, "spout": 0.62}[kind]
        _gable(surface, kit, kind, half, eave, rise, look, near, density, seed)
        ridge = eave + wide * 0.5
        with kit.light(1.5):
            for s in (-1, 1):
                kit.use("slates", tint)
                kit.surface([[(s * half, eave, -0.3), (s * half, eave, -deep)],
                             [(0.0, ridge, -0.3), (0.0, ridge, -deep)]], flip=s < 0)
    # Chimneys on the walls between the houses.
    with walls.light(0.0), kit.light(0.0):
        z = -deep * float(rng.uniform(0.3, 0.6))
        x = half - 0.35
        top = ridge + 0.5
        walls.use("brick", b.BRICK[1])
        _box(walls, x - 0.32, eave - 0.3, z - 0.42, x + 0.32, top, z + 0.42, 0.0, 1)
        kit.use("concrete", b.STONE)
        _box(kit, x - 0.38, top, z - 0.48, x + 0.38, top + 0.1, z + 0.48)
        kit.use("plain", (0.68, 0.38, 0.27))
        for k in (-0.22, 0.22):
            with kit.at(x, top + 0.1, z + k):
                kit.turned([(0.1, 0.0), (0.08, 0.34), (0.0, 0.34)], 7 if near else 4)


def _shop(kit, a, c, tone, what, near, half, door):
    """A shop window in a wooden front, its board, an awning and a sign."""
    kit.use("timber", tone)
    for x0, y0, x1, y1 in ((a, 0.45, c, 0.95), (a, 0.95, a + 0.09, 2.75), (c - 0.09, 0.95, c, 2.75),
                           (a + 0.09, 2.66, c - 0.09, 2.75), (a + 0.09, 2.18, c - 0.09, 2.25)):
        _box(kit, x0, y0, -0.12, x1, y1, -0.02)
    parts = max(2, round((c - a) / 1.0))
    for i in range(1, parts):
        x = a + (c - a) * i / parts
        _box(kit, x - 0.03, 0.95, -0.12, x + 0.03, 2.66, -0.03)
    asleep, kit.asleep = kit.asleep, 0.0
    b.pane(kit, a, 0.9, c, 2.7, -0.1)
    kit.asleep = asleep
    # The board above it reaches over the whole front.
    kit.use("timber", tone)
    _box(kit, -half + 0.08, 3.02, 0.0, half - 0.08, 3.36, 0.09, 0.012 if near else 0.0, 0)
    kit.use("plain", (0.85, 0.7, 0.36))
    _box(kit, -half + 0.2, 3.09, 0.09, half - 0.2, 3.105, 0.097)
    _box(kit, -half + 0.2, 3.275, 0.09, half - 0.2, 3.29, 0.097)
    awning(kit, a - 0.1, c + 0.1, 3.0)
    if near:
        hanging_sign(kit, (half - 0.35) if door == 0 else (-half + 0.35), 3.75, what)


ROW = [("step", ("brick", "own", b.BRICK[0])), ("neck", ("plaster", "wall", (1, 1, 1))),
       ("cornice", ("plaster", "wall_2", (1, 1, 1))), ("spout", ("brick", "own", b.BRICK[1])),
       ("bell", ("plaster", "own", (0.93, 0.89, 0.79))), ("step", ("plaster", "wall", (1, 1, 1))),
       ("neck", ("brick", "own", b.BRICK[2])), ("cornice", ("brick", "own", b.BRICK[0])),
       ("bell", ("plaster", "wall_2", (1, 1, 1))), ("spout", ("plaster", "own", (0.68, 0.74, 0.74)))]
SHUTTERS = [None, (BOTTLE, "own"), None, ((0.72, 0.72, 0.72), "accent"), (NIGHT, "own"), None,
            ((0.86, 0.84, 0.78), "own")]


def row(walls, kit, x0, x1, seed, near=True, density=8.0, shops=(), storeys=(3, 4), first=0, deep=10.0, hidden=False,
        flat=False):
    """Houses wall to wall from x0 to x1, at z 0."""
    rng = np.random.default_rng(seed)
    widths = []
    while sum(widths) < x1 - x0 - 2.5:
        widths.append(float(rng.uniform(5.2, 7.6)))
    widths = np.array(widths) * (x1 - x0) / sum(widths)
    x = x0
    for i, wide in enumerate(widths):
        kind, look = ROW[(first + i) % len(ROW)]
        with b.both(walls, kit, x + wide / 2, 0.0, 0.0):
            canal_house(walls, kit, float(wide), int(rng.integers(storeys[0], storeys[1] + 1)), seed + i, kind, look,
                        shop=dict(shops).get(i), near=near, shutter=SHUTTERS[(first + i) % len(SHUTTERS)],
                        flowers=i % 3 != 1, density=density, deep=deep, lamp=i % 2 == 0,
                        hidden=hidden, flat=flat, ends=[s for s, last in ((-1, 0), (1, len(widths) - 1)) if i == last])
        x += wide
