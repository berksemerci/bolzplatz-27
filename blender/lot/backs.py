# SPDX-License-Identifier: GPL-2.0-or-later
"""The houses around the lot, as one sees them from behind: extensions, back
doors, pipes; the wall that shows where a house once stood; garages.
Imported by together.py. Fronts lie at z = 0 and face positive z."""
import math

import numpy as np

import buildings as b
import junk
import yard

CHIMNEY = (0.68, 0.45, 0.33)
FRAME = (0.88, 0.86, 0.8)
CURTAINS = [(0.88, 0.85, 0.78), (0.8, 0.72, 0.56), (0.62, 0.66, 0.58), (0.78, 0.66, 0.6)]


def window(kit, x, y, wide, high, across=2, up=2, curtain=True):
    """A window with curtains behind it."""
    b.window(kit, x, y, wide, high, z=-0.12, across=across, up=up, paint=FRAME, plain=True, thin=0.05)
    if not curtain:
        return
    kind = kit.rng.random()
    paint = CURTAINS[int(kit.rng.integers(len(CURTAINS)))]
    kit.use("canvas", paint, size=0.5)
    z = -0.112

    def strip(x0, x1, y0, y1):
        kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
                [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])

    if kind < 0.55:
        for s in (-1, 1):
            strip(*sorted((x + s * wide * 0.27, x + s * wide * 0.47)), y + 0.05, y + high - 0.05)
    elif kind < 0.8:
        strip(x - wide * 0.46, x + wide * 0.46, y + high * 0.55, y + high - 0.05)


def slope(kit, x0, x1, eave, ridge, front, middle, layer="slates", paint=b.SLATE, density=4.0, over=0.28):
    """One side of a roof whose ridge runs along x, seen from its eave."""
    fall = (ridge - eave) / (front - middle)
    low = (eave - fall * over, front + over)
    flip = front < middle
    with kit.light(density):
        kit.use(layer, paint)
        rows = [[(x0, low[0], front + (over if not flip else -over)), (x1, low[0], front + (over if not flip else -over))],
                [(x0, ridge, middle), (x1, ridge, middle)]]
        if flip:
            fall = (ridge - eave) / (middle - front)
            y = eave - fall * over
            rows[0] = [(x0, y, front - over), (x1, y, front - over)]
        kit.surface(rows, flip=flip)


def chimney(walls, kit, x, z, top, wide=0.95, pots=3):
    with walls.light(0.0):
        walls.use("brick", CHIMNEY)
        walls.box((x - wide / 2, top - 2.2, z - 0.3), (x + wide / 2, top, z + 0.3), 0.0, 1)
        walls.box((x - wide / 2 - 0.05, top - 0.24, z - 0.35), (x + wide / 2 + 0.05, top - 0.08, z + 0.35), 0.0, 0)
    with kit.light(0.0):
        kit.use("concrete", b.STONE)
        kit.box((x - wide / 2 - 0.03, top, z - 0.33), (x + wide / 2 + 0.03, top + 0.07, z + 0.33), 0.0)
        for i in range(pots):
            kit.use("plaster", (0.74, 0.46, 0.33)).shade(0.1)
            with kit.at(x + (i - (pots - 1) / 2) * 0.27, top + 0.07, z):
                kit.turned([(0.1, 0.0), (0.085, 0.3), (0.105, 0.32), (0.105, 0.38), (0.0, 0.38)], 7)


def terrace_house(walls, kit, wide, seed, by, paint=(1, 1, 1), annexe=1, eave=5.5, deep=9.0):
    """The back of one house in a row of them. `annexe`: 1 or -1 puts the
    kitchen at that side, 0 leaves it out."""
    rng = np.random.default_rng(seed)
    half = wide / 2
    side = annexe if annexe else 1
    door = -side * (half - 1.15)
    up_x = [-half * 0.52, half * 0.5]
    holes = [(up_x[0] - 0.6, 3.35, up_x[0] + 0.6, 4.7), (up_x[1] - 0.4, 3.55, up_x[1] + 0.4, 4.7),
             (door - 0.48, 0.12, door + 0.48, 2.2)]
    low_window = None
    if not annexe:
        low_window = half * 0.42
        holes.append((low_window - 0.75, 0.85, low_window + 0.75, 2.2))
    elif wide > 7.4:
        low_window = door + side * 1.75
        holes.append((low_window - 0.55, 0.95, low_window + 0.55, 2.2))
    with walls.light(6.0):
        b.wall(walls, -half, half, 0.0, eave, holes, by=by, paint=paint, deep=0.13)
    window(kit, up_x[0], 3.35, 1.2, 1.35)
    window(kit, up_x[1], 3.55, 0.8, 1.15, across=1)
    if low_window is not None:
        w = 1.5 if not annexe else 1.1
        window(kit, low_window, 0.85 if not annexe else 0.95, w, 1.35 if not annexe else 1.25, across=3 if w > 1.2 else 2)
    with kit.light(0.0):
        # The back door, half of it glass, with a step and a mat of light.
        tone = [(0.42, 0.5, 0.44), (0.56, 0.4, 0.3), (0.78, 0.74, 0.64), (0.44, 0.47, 0.5)][int(rng.integers(4))]
        kit.use("timber", tone)
        kit.box((door - 0.48, 0.12, -0.13), (door + 0.48, 2.2, -0.08), 0.0, 1)
        b.pane(kit, door - 0.3, 1.15, door + 0.3, 1.98, -0.075)
        kit.use("concrete", b.STONE)
        kit.box((door - 0.65, 0.0, -0.1), (door + 0.65, 0.12, 0.5), 0.015, 0)
        kit.box((-half, eave - 0.02, -0.05), (half, eave + 0.1, 0.12), 0.0, 0)
        # Gutter and pipes.
        kit.use("steel", (0.36, 0.38, 0.37))
        kit.tube([(-half, eave - 0.03, 0.31), (half, eave - 0.03, 0.31)], 0.06, 5)
        x = side * (half - 0.16)
        kit.tube([(x, eave - 0.08, 0.28), (x, eave - 0.4, 0.07), (x, 2.6 if annexe else 0.1, 0.07)], 0.04, 5)
        x = up_x[1] + 0.62
        kit.tube([(x, 0.0 if not annexe or x * side < 0 else 2.6, 0.08), (x, 3.4, 0.08), (x, eave + 0.7, 0.2)], 0.05, 5)
        kit.tube([(x, 3.4, 0.08), (x - 0.25, 3.5, 0.08), (x - 0.25, 3.62, 0.02)], 0.035, 5)
        if rng.random() < 0.4:
            # Something to catch far programmes with.
            dish = -half * 0.05
            kit.use("plain", (0.78, 0.78, 0.76))
            kit.tube([(dish, 4.9, 0.0), (dish, 4.9, 0.25)], 0.02, 4)
            with kit.at(dish, 4.95, 0.3, tilt=70, turn=25):
                kit.turned([(0.0, 0.0), (0.2, 0.03), (0.33, 0.1), (0.32, 0.105), (0.0, 0.02)], 12)
    if annexe:
        w, d, low, high = 2.9, 3.1, 2.35, 3.15
        cx = side * (half - w / 2)
        with b.both(walls, kit, cx, 0.0, d):
            with walls.light(6.0):
                b.wall(walls, -w / 2, w / 2, 0.0, low, [(-0.65, 0.95, 0.65, 2.05)], by=by, paint=paint, deep=0.13)
                for s, turn in ((1, 90), (-1, -90)):
                    with walls.at(s * w / 2, 0.0, -d / 2, turn=turn):
                        b.wall(walls, -d / 2, d / 2, 0.0, low, by=by, paint=paint)
            window(kit, 0.0, 0.95, 1.3, 1.1, across=2, up=1)
            for s in (-1, 1):
                kit.use("plaster", (0.8, 0.77, 0.7))
                points = [(s * w / 2, low, 0.0), (s * w / 2, low, -d), (s * w / 2, high, -d)]
                kit.add(points if s > 0 else points[::-1], [[0, 1, 2]], [(0, 0), (d, 0), (d, high - low)])
            slope(kit, -w / 2 - 0.12, w / 2 + 0.12, low, high, 0.0, -d, over=0.16, density=6.0)
            with kit.light(0.0):
                kit.use("steel", (0.36, 0.38, 0.37))
                kit.tube([(-w / 2 - 0.1, low - 0.08, 0.2), (w / 2 + 0.1, low - 0.08, 0.2)], 0.045, 5)
                kit.tube([(-side * (w / 2 - 0.1), low - 0.1, 0.18), (-side * (w / 2 - 0.1), low - 0.3, 0.05),
                          (-side * (w / 2 - 0.1), 0.05, 0.05)], 0.032, 5)
    # The roof, a skylight in some.
    ridge = eave + 3.1
    paint = b.SLATE if rng.random() < 0.55 else (0.86, 0.6, 0.48)
    slope(kit, -half, half, eave, ridge, 0.0, -deep / 2, paint=paint)
    slope(kit, -half, half, eave, ridge, -deep, -deep / 2, paint=paint, density=1.0)
    with kit.light(0.0):
        kit.use("slates", tuple(p * 0.9 for p in paint))
        kit.tube([(-half, ridge, -deep / 2), (half, ridge, -deep / 2)], 0.1, 5)
        if rng.random() < 0.5:
            t0, t1 = 0.35, 0.6
            x = rng.uniform(-half * 0.4, half * 0.4)
            p = [(x + sx * 0.4, eave + (ridge - eave) * t + 0.07, -deep / 2 * t) for sx, t in ((-1, t0), (1, t0), (1, t1), (-1, t1))]
            kit.use("plain", (0.6, 0, 0), "lit")
            kit.add(p, [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
    return door


def row_end(walls, x, eave, deep, turn, by, paint=(1, 1, 1)):
    """The side wall that closes a row."""
    with walls.at(x, 0.0, -deep / 2, turn=turn), walls.light(2.0):
        b.wall(walls, -deep / 2, deep / 2, 0.0, eave, gable=3.1, by=by, paint=paint)


def _patch(kit, points, paint, z, layer="plaster", density=10.0):
    """A flat piece of plaster on a wall."""
    kit.use(layer, paint)
    p = np.asarray(points, dtype=float)
    low = p.min(0)
    with kit.light(density):
        kit.add([(x, y, z) for x, y in points], [list(range(len(points)))], points,
                [tuple(q - low) for q in p], [0], [tuple(p.max(0) - low)])


def gable_wall(walls, kit, wide=13.0, eave=6.4, ridge=10.4, deep=12.0):
    """A tall house whose neighbour was pulled down. Its wall still shows the
    rooms: plaster in the colours of each, the line of the roof, the stairs,
    two fireplaces one above the other."""
    half = wide / 2
    rise = ridge - eave
    tint = (0.76, 0.53, 0.37)
    small = [(half - 2.3, 3.7, half - 1.6, 4.6)]
    with walls.light(9.0):
        b.wall(walls, -half, half, 0.0, eave, small, gable=rise, paint=tint, deep=0.13)
    with walls.light(2.0):
        for s, turn in ((1, 90), (-1, -90)):
            with walls.at(s * half, 0.0, -deep / 2, turn=turn):
                b.wall(walls, -deep / 2, deep / 2, 0.0, eave, paint=tint)
        with walls.at(0.0, 0.0, -deep, turn=180):
            b.wall(walls, -half, half, 0.0, eave, gable=rise, paint=tint)
    b.window(kit, half - 1.95, 3.7, 0.7, 0.9, z=-0.12, across=1, up=2, plain=True)
    b.roof(kit, half, eave, ridge, 0.0, -deep, over=0.25, density=3.0, paint=b.SLATE)
    # The house that is gone: narrower, lower, a little to the left.
    x0, x1, e, r = -half + 0.7, 2.6, 4.75, 7.5
    m = (x0 + x1) / 2
    floor = 2.55
    stairs = x1 - 1.75
    z = 0.012

    def top(x):
        return e + (r - e) * (1 - abs(x - m) / ((x1 - x0) / 2))

    chalk, green, ochre, rose = (0.88, 0.85, 0.78), (0.67, 0.7, 0.6), (0.84, 0.73, 0.54), (0.8, 0.67, 0.6)
    _patch(kit, [(x0, 0.1), (m - 0.1, 0.1), (m - 0.1, floor - 0.1), (x0, floor - 0.1)], ochre, z)
    _patch(kit, [(m - 0.1, 0.1), (stairs, 0.1), (stairs, floor - 0.1), (m - 0.1, floor - 0.1)], chalk, z)
    _patch(kit, [(x0, floor + 0.12), (m - 0.1, floor + 0.12), (m - 0.1, e), (x0, e)], green, z)
    _patch(kit, [(m - 0.1, floor + 0.12), (stairs, floor + 0.12), (stairs, e), (m - 0.1, e)], rose, z)
    _patch(kit, [(stairs, 0.1), (x1, 0.1), (x1, e), (stairs, e)], (0.8, 0.79, 0.74), z)
    # Under the roof the bricks were only washed with lime.
    _patch(kit, [(x0 + 0.1, e + 0.1), (x1 - 0.1, e + 0.1), (m, r - 0.12)], (0.8, 0.76, 0.69), z)
    with kit.light(0.0):
        # A dado and a strip of paper that has come off.
        kit.use("plaster", (0.55, 0.47, 0.36))
        kit.box((x0, 0.1, 0.0), (m - 0.1, 0.95, 0.02), 0.0, 0)
        kit.use("timber", (0.5, 0.4, 0.31))
        kit.box((x0, 0.95, 0.0), (m - 0.1, 1.02, 0.045), 0.0, 0)
        # The floor and the ends of its beams, sawn off.
        kit.box((x0, floor - 0.1, 0.0), (x1, floor + 0.03, 0.035), 0.0, 0)
        for x in np.arange(x0 + 0.3, stairs, 0.55):
            kit.use("timber", (0.42, 0.33, 0.26)).shade(0.2)
            kit.box((x - 0.05, floor - 0.27, 0.0), (x + 0.05, floor - 0.1, kit.between(0.04, 0.16)), 0.0, 2)
        # The stairs, as teeth on the wall.
        steps = 13
        for i in range(steps):
            t = i / steps
            sx = stairs + 0.06 + t * (x1 - stairs - 0.2)
            y = 0.1 + (i + 1) * (floor + 0.1) / steps
            kit.use("timber", (0.46, 0.35, 0.27))
            kit.box((sx, y - 0.2, 0.0), (sx + (x1 - stairs) / steps + 0.02, y, 0.03), 0.0, 0)
        # The flue: soot over two fireplaces.
        flue = m - 1.75
        kit.use("plaster", (0.36, 0.33, 0.31))
        kit.add([(flue - 0.32, floor + 1.15, 0.016), (flue + 0.32, floor + 1.15, 0.016), (flue + 0.22, e + 1.2, 0.016),
                 (flue - 0.18, e + 1.2, 0.016)], [[0, 1, 2, 3]], [(0, 0), (0.6, 0), (0.5, 3), (0.1, 3)])
        for y, w in ((0.1, 0.55), (floor + 0.12, 0.42)):
            b.dark(kit, flue - w, y, flue + w, y + 0.95, 0.02)
            kit.use("concrete", (0.82, 0.8, 0.75))
            kit.box((flue - w - 0.16, y, 0.0), (flue - w, y + 1.0, 0.09), 0.012, 1)
            kit.box((flue + w, y, 0.0), (flue + w + 0.16, y + 1.0, 0.09), 0.012, 1)
            kit.box((flue - w - 0.26, y + 0.97, 0.0), (flue + w + 0.26, y + 1.07, 0.2), 0.015, 0)
        # The line of the old roof in tar and lead.
        kit.use("steel", (0.36, 0.35, 0.34))
        for s, x in ((-1, x0), (1, x1)):
            kit.beam((x - (0.25 if s < 0 else -0.25), e - 0.2, 0.02), (m, r, 0.02), 0.03, 0.16, 0.0)
    # Stumps of its walls, bitten off.
    with walls.light(0.0):
        for x, tall in ((x0 - 0.12, 1.7), (x1 + 0.12, 0.9)):
            y = 0.0
            while y < tall:
                reach = 0.5 * (1 - y / tall) + kit.between(0.02, 0.16)
                walls.use("brick", b.BRICK[0]).shade(0.05)
                walls.box((x - 0.115, y, 0.0), (x + 0.115, y + 0.15, reach), 0.0, 0)
                y += 0.15
    chimney(walls, kit, -half * 0.35, -3.0, ridge + 0.6, 1.3, 4)
    return x0, x1


def garages(walls, kit, count, wide):
    """A row of garages with a flat roof. The gutter still holds a ball."""
    high, deep = 2.35, 5.6
    long = count * wide
    paints = [((1, 1, 1), "accent"), ((0.72, 0.7, 0.62), "own"), ((0.55, 0.6, 0.52), "own"),
              ((0.66, 0.5, 0.36), "own"), ((0.78, 0.75, 0.68), "own"), ((0.5, 0.55, 0.56), "own")]
    holes = [(i * wide + 0.3, 0.02, (i + 1) * wide - 0.3, 2.08) for i in range(count)]
    with walls.light(7.0):
        b.wall(walls, 0.0, long, 0.0, high, holes, paint=(0.82, 0.68, 0.5), deep=0.14)
        for x, turn in ((long, 90), (0.0, -90)):
            with walls.at(x, 0.0, -deep / 2, turn=turn):
                b.wall(walls, -deep / 2, deep / 2, 0.0, high, paint=(0.82, 0.68, 0.5))
    for i, (x0, y0, x1, y1) in enumerate(holes):
        paint, by = paints[i % len(paints)]
        ajar = i == 3
        with kit.light(0.0):
            b.dark(kit, x0, y0, x1, y1, -0.139)
            lift = 0.55 if ajar else 0.0
            # The door: folded steel, its folds upright.
            kit.use("sheet", paint, by, size=1.35)
            p = [(x0 + 0.02, 0.03 + lift, -0.1 + 0.25 * lift), (x1 - 0.02, 0.03 + lift, -0.1 + 0.25 * lift),
                 (x1 - 0.02, y1, -0.1), (x0 + 0.02, y1, -0.1)]
            kit.add(p, [[0, 1, 2, 3]], [(q[1], -q[0]) for q in p])
            kit.use("steel", tuple(c * 0.85 for c in paint), by)
            z = -0.08 + 0.25 * lift
            kit.box((x0 + 0.02, 0.03 + lift, z - 0.02), (x1 - 0.02, 0.12 + lift, z + 0.015), 0.0, 0)
            kit.use("iron")
            kit.block(((x0 + x1) / 2, 0.85 + lift * 0.6, z + 0.03), (0.16, 0.05, 0.05), 0.01)
    with kit.light(5.0):
        kit.use("plaster", (0.45, 0.45, 0.44))
        kit.box((-0.15, high, -deep - 0.1), (long + 0.15, high + 0.16, 0.22), 0.0, 0)
    with kit.light(0.0):
        kit.use("timber", (0.8, 0.78, 0.7))
        kit.box((-0.18, high - 0.02, 0.2), (long + 0.18, high + 0.18, 0.24), 0.0, 0)
        kit.use("steel", (0.6, 0.62, 0.6))
        kit.tube([(-0.2, high + 0.03, 0.31), (long + 0.2, high + 0.0, 0.31)], 0.07, 6)
        kit.tube([(long + 0.05, high, 0.31), (long + 0.05, high - 0.25, 0.08), (long + 0.05, 0.05, 0.08)], 0.04, 5)
        with kit.at(wide * 4.35, high + 0.17, 0.33, turn=40, tilt=25):
            junk.football(kit, 0.115)
    with kit.at(wide * 3, 2.42, 0.02), kit.light(0.0):
        b.wall_lamp(kit)


## What the houses of a street are made of: the brick of the ground's houses,
## bricks of their own, and now and then plaster.
FRONTS = [("brick", "wall", (1.0, 1.0, 1.0)), ("brick", "own", (0.74, 0.55, 0.39)),
          ("brick", "wall_2", (1.0, 1.0, 1.0)), ("plaster", "own", (0.86, 0.82, 0.73)),
          ("brick", "wall", (0.9, 0.96, 0.94)), ("brick", "own", (0.8, 0.67, 0.49)),
          ("brick", "wall_2", (0.95, 1.0, 1.0))]


def _flat(kit, x0, y0, x1, y1, z):
    kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
            [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


def _far_window(kit, x, y, wide, high, bars=True):
    """A window as one sees it from across the street: frame, glass, a cross."""
    a, c = x - wide / 2, x + wide / 2
    with kit.light(0.0):
        kit.use("concrete", b.STONE)
        _flat(kit, a - 0.1, y - 0.12, c + 0.1, y + 0.02, 0.03)
        b.pane(kit, a, y, c, y + high, 0.02)
        kit.use("plain", FRAME)
        for x0, x1 in ((a, a + 0.08), (c - 0.08, c)):
            _flat(kit, x0, y, x1, y + high, 0.03)
        _flat(kit, a, y + high - 0.08, c, y + high, 0.03)
        if bars:
            kit.use("plain", FRAME)
            _flat(kit, x - 0.03, y + 0.05, x + 0.03, y + high - 0.05, 0.028)
            _flat(kit, a + 0.05, y + high * 0.5 - 0.03, c - 0.05, y + high * 0.5 + 0.03, 0.028)


def street_house(walls, kit, wide, storeys, seed, density=2.2, deep=9.0, near=True):
    """A house in a street, a little further away. `near`: with openings in
    its walls and all that lies in them."""
    rng = np.random.default_rng(seed)
    layer, by, paint = FRONTS[seed % len(FRONTS)]
    surface = walls if layer == "brick" else kit
    half, eave = wide / 2, 0.35 + 2.7 * storeys
    bays = 3 if wide > 8.8 else 2
    door = int(rng.integers(bays))
    holes, panes = [], []
    for i in range(bays):
        x = -half + (i + 0.5) * wide / bays
        for s in range(storeys):
            y = 0.9 + s * 2.7
            if s == 0 and i == door:
                holes.append((x - 0.5, 0.1, x + 0.5, 2.35))
                continue
            w = 1.5 if s == 0 else 1.1
            holes.append((x - w / 2, y, x + w / 2, y + 1.45))
            panes.append((x, y, w))
    with surface.light(density):
        b.wall(surface, -half, half, 0.0, eave, holes if near else (), layer=layer, by=by, paint=paint, deep=0.13)
    with surface.light(0.6):
        if near:
            with surface.at(0.0, 0.0, -deep, turn=180):
                b.wall(surface, -half, half, 0.0, eave, layer=layer, by=by, paint=paint)
        for s, turn in ((1, 90), (-1, -90)):
            with surface.at(s * half, 0.0, -deep / 2, turn=turn):
                b.wall(surface, -deep / 2, deep / 2, 0.0, eave, gable=3.0, layer=layer, by=by, paint=paint)
    for x, y, w in panes:
        if near:
            window(kit, x, y, w, 1.45, across=2 if w < 1.4 else 3)
        else:
            _far_window(kit, x, y, w, 1.45, density > 1.0)
    x = -half + (door + 0.5) * wide / bays
    tone = [(0.46, 0.53, 0.47), (0.6, 0.45, 0.34), (0.5, 0.52, 0.52), (0.72, 0.66, 0.54)][int(rng.integers(4))]
    with kit.light(0.0):
        kit.use("timber", tone)
        if near:
            kit.box((x - 0.5, 0.1, -0.13), (x + 0.5, 2.05, -0.08), 0.0, 1)
            b.pane(kit, x - 0.44, 2.08, x + 0.44, 2.32, -0.1)
            kit.use("steel", (0.36, 0.38, 0.37))
            kit.tube([(half - 0.12, eave - 0.1, 0.1), (half - 0.12, 0.1, 0.06)], 0.045, 4, caps=False)
        else:
            _flat(kit, x - 0.5, 0.0, x + 0.5, 2.1, 0.02)
        kit.use("concrete", b.STONE)
        if near:
            kit.box((x - 0.65, 0.0, -0.1), (x + 0.65, 0.13, 0.35), 0.0, 0)
        _flat(kit, -half, eave - 0.14, half, eave + 0.04, 0.03)
    roof = b.SLATE if rng.random() < 0.6 else (0.84, 0.62, 0.5)
    slope(kit, -half - 0.04, half + 0.04, eave, eave + 3.0, 0.0, -deep / 2, paint=roof, density=0.6)
    slope(kit, -half - 0.04, half + 0.04, eave, eave + 3.0, -deep, -deep / 2, paint=roof, density=0.4)
    if near:
        chimney(walls, kit, half - 0.5, -deep / 2, eave + 4.1, 0.9, 2)
    else:
        with walls.light(0.0):
            walls.use("brick", CHIMNEY)
            walls.box((half - 0.95, eave + 2.0, -deep / 2 - 0.3), (half - 0.05, eave + 4.0, -deep / 2 + 0.3), 0.0, 1)
