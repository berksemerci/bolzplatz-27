# SPDX-License-Identifier: GPL-2.0-or-later
"""The stalls of the market: frames of timber under striped canvas, a counter
behind a cloth, and what belongs to selling. Imported by market_gathered.py.
A stall stands with its middle on the origin and its customers at positive
z."""
import math

import numpy as np

import cargo
import market_goods as goods
import market_plan as p

OAK = (0.66, 0.5, 0.35)
LINEN = [(0.8, 0.73, 0.6), (0.66, 0.68, 0.57), (0.76, 0.66, 0.54), (0.64, 0.66, 0.68)]
HALF, FRONT, BACK = 1.62, 0.98, -0.98


def _canvas(kit, stripes, style):
    """The roof, its stripes running down the slope, with a hem of flaps."""
    paint, by = stripes
    hem = None
    count, half = 11, HALF + 0.14
    if by == "plain":
        count, by, hem = 5, "own", ((1, 1, 1), "accent")
    if style == 0:
        line = [(1.3, 2.18), (0.95, 2.33), (0.45, 2.58), (0.0, 2.84), (-0.5, 2.6), (-1.0, 2.35), (-1.24, 2.24)]
    else:
        line = [(1.3, 2.14), (0.9, 2.3), (0.3, 2.5), (-0.35, 2.7), (-1.06, 2.9)]
    step = 2 * half / count
    for i in range(count):
        a, c = -half + i * step, -half + (i + 1) * step
        kit.use("canvas", paint if i % 2 == 0 or hem else p.CREAM, by if i % 2 == 0 else "own")
        if i % 2 == 0:
            kit.shade(0.03)
        m = (a + c) / 2
        # It hangs a little between the rafters.
        dip = -0.035 * math.cos(m / half * math.pi * 1.5)
        rows = [[(a, y + dip * (0 < k < len(line) - 1), z), (c, y + dip * (0 < k < len(line) - 1), z)]
                for k, (z, y) in enumerate(line)]
        kit.surface(rows)
        kit.surface([[(q[0], q[1] - 0.014, q[2]) for q in row] for row in rows], flip=True)
        for z, y, flip in ((line[0][0], line[0][1], False), (line[-1][0], line[-1][1], True)):
            if flip and style:
                continue
            ring = [(a, y, z), (a, y - 0.13, z), (a + step * 0.25, y - 0.2, z), (c - step * 0.25, y - 0.2, z),
                    (c, y - 0.13, z), (c, y, z)]
            uv = [(q[0], q[1]) for q in ring]
            if hem:
                kit.use("canvas", *hem)
            kit.add(ring, [list(range(6))], uv)
            kit.add([(q[0], q[1], q[2] - 0.006) for q in ring][::-1], [list(range(6))], uv[::-1])
    return line


def _frame(kit, line):
    kit.use("plain", OAK).shade(0.08)
    top = {FRONT: 2.2, BACK: line[-1][1] - 0.12 if len(line) == 5 else 2.24}
    for x in (-HALF, HALF):
        for z in (FRONT, BACK):
            kit.box((x - 0.035, p.GROUND, z - 0.035), (x + 0.035, top[z], z + 0.035), 0.0, 1)
        kit.beam((x, top[FRONT], FRONT), (x, top[BACK], BACK), 0.05, 0.06, 0.0)
        for (z0, y0), (z1, y1) in zip(line, line[1:]):
            kit.beam((x, y0 - 0.08, z0), (x, y1 - 0.08, z1), 0.045, 0.05, 0.0)
        kit.beam((x, 1.75, BACK), (x, 2.26, BACK + 0.5), 0.04, 0.05, 0.0)
    for z in (FRONT, BACK):
        kit.box((-HALF, top[z] - 0.05, z - 0.03), (HALF, top[z] + 0.01, z + 0.03), 0.0, 0)
    for s in (-1, 1):
        kit.beam((s * HALF, 1.82, FRONT), (s * (HALF - 0.42), 2.27, FRONT), 0.04, 0.05, 0.0)


def _skirt(kit, paint, top=0.74, z=0.86):
    """Cloth that hangs from the counter to the ground, in folds."""
    kit.use("canvas", paint).shade(0.05)
    xs = np.linspace(-1.52, 1.52, 27)
    for flip, off in ((False, 0.0), (True, -0.01)):
        kit.surface([[(x, 0.02 + p.GROUND, z + off + 0.035 * math.sin(i * 2.1) + 0.02) for i, x in enumerate(xs)],
                     [(x, top * 0.5, z + off + 0.022 * math.sin(i * 2.1) + 0.01) for i, x in enumerate(xs)],
                     [(x, top, z + off) for x in xs]], flip=flip)
    for s in (-1, 1):
        kit.surface([[(s * 1.52, 0.0, z), (s * 1.52, 0.0, -0.5)], [(s * 1.52, top, z), (s * 1.52, top, -0.5)]],
                    flip=s < 0)


def scales(kit):
    """Scales with a round face and a pan."""
    kit.use("steel", (0.55, 0.62, 0.56))
    kit.box((-0.15, 0.0, -0.1), (0.15, 0.07, 0.1), 0.015, 0)
    kit.box((-0.05, 0.07, -0.05), (0.05, 0.24, 0.05), 0.012, 1)
    with kit.at(0.0, 0.34, 0.0, tilt=90):
        kit.turned([(0.0, -0.05), (0.14, -0.05), (0.14, 0.05), (0.12, 0.052)], 16)
        kit.use("plain", (0.95, 0.94, 0.9))
        kit.turned([(0.12, 0.05), (0.0, 0.051)], 16)
        kit.use("plain", (0.7, 0.2, 0.16))
        kit.box((-0.006, 0.052, -0.1), (0.006, 0.055, 0.02), 0.0, 2)
    kit.use("steel", (0.8, 0.82, 0.82))
    with kit.at(0.0, 0.5, 0.0):
        kit.turned([(0.0, 0.0), (0.12, 0.01), (0.17, 0.05), (0.16, 0.05), (0.11, 0.02), (0.0, 0.012)], 12)


def bags(kit):
    """Paper bags on a hook."""
    for i in range(3):
        kit.use("plain", (0.78, 0.64, 0.46)).shade(0.06)
        kit.box((-0.1 + i * 0.015, -0.34, i * 0.012), (0.1 + i * 0.015, 0.0, i * 0.012 + 0.008), 0.0, 1)


def slate(kit, wide=0.36, high=0.25):
    """A small slate in a wooden frame that nobody has written on."""
    kit.use("plain", (0.24, 0.27, 0.27))
    kit.box((-wide / 2, 0.0, -0.01), (wide / 2, high, 0.008), 0.0, 0)
    kit.use("plain", (0.74, 0.58, 0.4))
    for low, top in (((-wide / 2 - 0.025, -0.025), (wide / 2 + 0.025, 0.0)), ((-wide / 2 - 0.025, high),
                     (wide / 2 + 0.025, high + 0.025)), ((-wide / 2 - 0.025, 0.0), (-wide / 2, high)),
                     ((wide / 2, 0.0), (wide / 2 + 0.025, high))):
        kit.box((*low, -0.015), (*top, 0.016), 0.0)


def bulb(kit):
    """A lamp under a shade of enamel, on its flex."""
    kit.use("rubber")
    kit.tube([(0, 0.36, 0), (0, 0.14, 0)], 0.008, 3)
    kit.use("steel", (0.42, 0.5, 0.45))
    kit.turned([(0.17, 0.0), (0.15, 0.03), (0.05, 0.1), (0.0, 0.155)], 8)
    kit.use("plain", (0.94, 0.93, 0.88))
    kit.turned([(0.03, 0.09), (0.165, 0.0)], 8)
    kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
    kit.turned([(0.0, -0.05), (0.05, -0.01), (0.025, 0.07)], 7)


def stall(kit, what, stripes, seed, sheet=None):
    """A stall that sells `what`."""
    kit.density = 0.0
    line = _canvas(kit, stripes, 1 if seed % 3 == 1 else 0)
    _frame(kit, line)
    _skirt(kit, LINEN[seed % 4])
    kit.use("plain", (0.74, 0.58, 0.42))
    steep = {"fruit": 11, "greens": 9, "bread": 10, "fish": 11, "spices": 10, "honey": 6}.get(what, 3)
    with kit.at(0.0, 0.76 + 0.54 * math.sin(math.radians(steep)), 0.33, tilt=steep):
        kit.box((-1.52, -0.03, -0.9), (1.52, 0.0, 0.54), 0.0, 0)
        if what == "fruit":
            goods.fruit(kit, seed)
        else:
            goods.SOLD[what](kit)
    if sheet if sheet is not None else seed % 2 == 0:
        # A sheet at the back keeps the wind off.
        kit.use("canvas", (0.82, 0.77, 0.66)).shade(0.04)
        xs = np.linspace(-HALF, HALF, 9)
        for flip in (False, True):
            kit.surface([[(x, y, BACK + 0.03 * math.sin(i * 1.9) - 0.01 * flip) for i, x in enumerate(xs)]
                         for y in (0.35, 1.3, 2.28)], flip=flip)
    for x in (-0.75, 0.75):
        with kit.at(x, 2.12, 0.3):
            bulb(kit)
    with kit.at(1.38, 0.84, 0.6, turn=-14):
        if what in ("fruit", "greens", "cheese", "fish", "spices"):
            scales(kit)
    with kit.at(-HALF + 0.02, 1.9, FRONT + 0.05, turn=4):
        bags(kit)
    with kit.at(HALF - 0.34, 1.62, FRONT + 0.03, turn=-3):
        slate(kit)
        kit.use("rope")
        for x in (-0.14, 0.14):
            kit.tube([(x, 0.26, 0), (x, 0.56, 0)], 0.005, 3)
    # Empty crates behind it.
    for i in range(1 + seed % 3):
        with kit.at(-1.2 + 0.08 * i, 0.02 + i * 0.27, -1.45, turn=kit.between(-6, 6)):
            goods.tray(kit, 0.0, 0.0, 0.6, 0.42, 0.25, (0.74, 0.6, 0.44))


def flower_stand(kit):
    """Steps full of buckets, each with flowers of one kind, under a large
    sunshade."""
    kit.density = 0.0
    kit.use("plain", OAK)
    for i, (z, y) in enumerate(((0.55, 0.26), (0.1, 0.56), (-0.35, 0.86))):
        kit.box((-1.5, y - 0.04, z - 0.2), (1.5, y, z + 0.2), 0.0, 0)
        for x in (-1.4, 0.0, 1.4):
            kit.box((x - 0.03, p.GROUND, z - 0.03), (x + 0.03, y - 0.04, z + 0.03), 0.0, 1)
        for k in range(6 - i % 2):
            tone, kind = goods.FLOWERS[(k + 3 * i) % 8]
            goods.bucket(kit, -1.25 + (k + 0.5 * (i % 2)) * 0.5, y, z, tone, kind, 0.94)
    for k in range(7):
        tone, kind = goods.FLOWERS[(k * 3 + 1) % 8]
        goods.bucket(kit, -1.62 + k * 0.54 + kit.between(-0.05, 0.05), p.GROUND, 1.05 + 0.12 * (k % 2), tone, kind,
                1.08)
    kit.use("plain", (0.78, 0.64, 0.46))
    kit.tube([(0.0, p.GROUND, -0.72), (0.0, 2.75, -0.72)], 0.03, 6)
    stripes = ((1, 1, 1), "accent")
    for i in range(12):
        def corners(r, y):
            return [(math.sin(a) * r, y, math.cos(a) * r - 0.5) for a in (i * math.pi / 6, (i + 1) * math.pi / 6)]
        kit.use("canvas", p.CREAM if i % 2 else stripes[0], "own" if i % 2 else stripes[1])
        rows = [corners(r, y) for r, y in ((1.95, 2.0), (1.92, 2.17), (1.0, 2.55), (0.0, 2.78))]
        kit.surface(rows)
        kit.surface([[(q[0], q[1] - 0.014, q[2]) for q in row] for row in rows], flip=True)


def pumpkin_cart(kit):
    """A handcart heaped with pumpkins."""
    kit.density = 0.0
    base = (0.66, 0.5, 0.36)
    with kit.at(0.0, 0.46, 0.0, roll=-5):
        for i in range(6):
            kit.use("timber", base).shade(0.14)
            z = -0.45 + i * 0.15
            kit.box((-0.85, 0.0, z + 0.004), (0.85, 0.03, z + 0.146), 0.0, 0)
        kit.use("plain", (1, 1, 1), "accent")
        for z in (-0.45, 0.45):
            kit.box((-0.85, 0.03, z - 0.014), (0.85, 0.26, z + 0.014), 0.0, 0)
        for x in (-0.84, 0.84):
            kit.box((x - 0.014, 0.03, -0.45), (x + 0.014, 0.26, 0.45), 0.0, 2)
        kit.use("timber", base)
        for z in (-0.42, 0.42):
            kit.box((-1.6, -0.07, z - 0.03), (0.86, 0.0, z + 0.03), 0.0, 0)
        for i, (x, z, r, up) in enumerate(((-0.6, -0.2, 0.21, 0), (-0.15, -0.24, 0.19, 0), (0.3, -0.18, 0.23, 0),
                                           (0.66, 0.1, 0.17, 0), (-0.62, 0.22, 0.18, 0), (-0.2, 0.2, 0.22, 0),
                                           (0.27, 0.24, 0.18, 0), (-0.35, 0.0, 0.19, 0.24), (0.08, 0.02, 0.2, 0.25),
                                           (0.46, 0.04, 0.16, 0.26))):
            goods.pumpkin(kit, x, 0.03 + up, z, r, [(0.88, 0.5, 0.18), (0.84, 0.6, 0.3), (0.62, 0.64, 0.42)][i % 3])
    for z in (-0.56, 0.56):
        cargo.wheel(kit, (0.1, 0.42, z), 0.42, 10)
    kit.use("iron")
    kit.tube([(0.1, 0.42, -0.6), (0.1, 0.42, 0.6)], 0.022, 6)
    kit.use("timber", base)
    for z in (-0.4, 0.4):
        kit.box((-0.95, 0.0, z - 0.025), (-0.9, 0.42, z + 0.025), 0.0, 1)


def tricycle(kit):
    """A delivery tricycle: two wheels and a box in front, one behind."""
    kit.density = 0.0
    frame = (0.24, 0.3, 0.28)
    for z in (-0.44, 0.44):
        _spoked(kit, (0.62, 0.31, z), 0.31)
    _spoked(kit, (-0.78, 0.33, 0.0), 0.33)
    kit.use("iron")
    kit.tube([(0.62, 0.31, -0.48), (0.62, 0.31, 0.48)], 0.018, 5)
    kit.use("plain", (1, 1, 1), "accent")
    kit.box((0.18, 0.42, -0.36), (1.08, 0.94, 0.36), 0.02, 0)
    kit.use("plain", p.CREAM)
    kit.box((0.14, 0.94, -0.4), (1.12, 1.0, 0.4), 0.015, 0)
    for z in (-0.364, 0.364):
        z0, z1 = sorted((z, z * 1.012))
        kit.box((0.3, 0.55, z0), (0.96, 0.82, z1), 0.0, 0)
    # A loaf and a wheel of cheese on its lid, tied down.
    with kit.at(0.45, 1.0, 0.02, turn=12):
        goods.tray(kit, 0.0, 0.0, 0.5, 0.42, 0.16, goods.WICKER)
        goods.heap(kit, 0.0, 0.0, 0.46, 0.38, 0.062, [(0.8, 0.52, 0.26), (0.74, 0.45, 0.2)], 0.12, 0.05, 0.75)
    kit.use("plain", frame)
    crank, seat, head = (-0.3, 0.36, 0.0), (-0.46, 0.82, 0.0), (0.06, 0.8, 0.0)
    for q, r in ((crank, seat), (crank, head), (seat, head), (crank, (-0.78, 0.33, 0.0)), (seat, (-0.78, 0.33, 0.0)),
                 (head, (0.2, 0.42, 0.0))):
        kit.tube([q, r], 0.019, 6)
    kit.tube([head, (0.02, 1.0, 0.0), (0.0, 1.02, 0.0)], 0.016, 5)
    kit.tube([(-0.16, 1.04, -0.3), (0.02, 1.03, -0.16), (0.03, 1.02, 0.16), (-0.16, 1.04, 0.3)], 0.014, 5)
    kit.tube([seat, (-0.5, 0.95, 0.0)], 0.014, 5)
    kit.use("rubber", (0.6, 0.45, 0.35))
    kit.box((-0.64, 0.95, -0.085), (-0.38, 1.0, 0.085), 0.02, 0)
    kit.use("iron")
    with kit.at(-0.3, 0.36, 0.05, tilt=90):
        kit.turned([(0.09, 0.0), (0.09, 0.012), (0.0, 0.012)], 12)


def _spoked(kit, at, radius):
    """A thin wheel with spokes of wire."""
    ring = [(at[0] + math.cos(a) * radius, at[1] + math.sin(a) * radius, at[2])
            for a in np.linspace(0, 2 * math.pi, 21)[:-1]]
    kit.use("rubber")
    kit.tube(ring, 0.022, 5, closed=True)
    kit.use("steel", (0.75, 0.77, 0.78))
    for i in range(10):
        a = math.pi * i / 5
        kit.tube([at, (at[0] + math.cos(a) * radius, at[1] + math.sin(a) * radius, at[2])], 0.005, 3, caps=False)
    kit.tube([(at[0], at[1], at[2] - 0.05), (at[0], at[1], at[2] + 0.05)], 0.025, 6)
