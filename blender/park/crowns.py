# SPDX-License-Identifier: GPL-2.0-or-later
"""The trees of the park, made of the same twigs as those of the harbour
(blender/harbour/trees.py): oaks and birches, a weeping willow for the pond,
spruces and pines for a park of firs, and shrubs. Imported by outing.py."""
import math

import numpy as np

import trees
from kit import unit

TURN = 2.399963
FIR = 3


def _cloud(leaves, clumps, middle, size, cards, low, high, shade=(0.22, 0.58, 0.26)):
    """Cards strewn over `clumps` (place, radius), lit as one crown."""
    rng = leaves.rng
    weight = np.array([r ** 2 for _, r in clumps])
    owner = rng.choice(len(clumps), cards, p=weight / weight.sum())
    for k in owner:
        at, r = clumps[k]
        d = unit(rng.normal(size=3))
        place = at + d * r * rng.uniform(0.55, 1.05)
        whole = (place - middle) / size
        far = float(np.linalg.norm(whole))
        looks = unit(d * 0.8 + unit(whole) * 0.8 + np.array((0.0, 0.14, 0.0)))
        open_ = np.clip(shade[0] + shade[1] * min(far, 1.1) ** 2 + shade[2] * looks[1], 0.12, 1.0)
        trees._card(leaves, place, unit(d + rng.normal(size=3) * 0.5), rng.uniform(low, high), int(rng.integers(0, 2)),
                    rng.uniform(0, 6.28), looks, float(open_))


def oak(wood, leaves, high=10.6, cards=700):
    """An old tree of a park: a stout trunk, limbs that spread, a wide crown
    one can walk under."""
    rng = wood.rng
    leaves.open = []
    wood.density = 0.0
    wood.use("bark")
    wood.tube([(0.0, -0.3, 0.0), (0.0, 0.1, 0.0), (0.03, 0.6, 0.0), (0.05, 1.8, 0.04), (0.0, 3.1, 0.0),
               (-0.1, 5.0, 0.05),
               (0.0, 7.5, 0.0)], [0.62, 0.46, 0.34, 0.29, 0.28, 0.16, 0.04], 10)
    for i in range(5):
        a = i * 1.26 + 0.4
        s, c = math.sin(a), math.cos(a)
        wood.tube([(s * 0.2, 0.34, c * 0.2), (s * 0.5, 0.08, c * 0.5), (s * 0.9, -0.1, c * 0.9)], [0.13, 0.09, 0.03], 5,
                  caps=False)
    middle = np.array((0.0, high * 0.66, 0.0))
    size = np.array((high * 0.44, high * 0.34, high * 0.42))
    clumps = []
    count = 17
    for i in range(count):
        a = i * TURN + rng.uniform(-0.25, 0.25)
        up = 0.96 - 1.72 * (i + 0.5) / count
        flat = math.sqrt(1 - up * up)
        at = middle + np.array((math.sin(a) * flat, up, math.cos(a) * flat)) * size * 0.72
        clumps.append((at, high * rng.uniform(0.13, 0.175)))
        start = np.array((0.0, 2.7 + max(at[1] - 3.6, 0.0) * 0.4, 0.0))
        knee = start * 0.5 + at * 0.5 + np.array((0.0, -0.25, 0.0))
        wood.use("bark")
        wood.tube([start, knee, at], [0.13, 0.075, 0.02], 5, caps=False)
    _cloud(leaves, clumps, middle, size, cards, high * 0.11, high * 0.165)


def birch(wood, leaves, high=9.6, cards=330):
    """Two pale trunks with dark scars, and twigs that hang."""
    rng = wood.rng
    leaves.open = []
    wood.density = 0.0
    clumps = []
    for turn, lean, tall in ((0.4, 0.07, 1.0), (3.4, 0.14, 0.86)):
        s, c = math.sin(turn), math.cos(turn)
        path = np.array([(s * (0.12 + lean * y), y, c * (0.12 + lean * y)) for y in np.linspace(-0.2,
                                                                                                high * tall * 0.94, 7)])
        radii = np.linspace(0.13, 0.02, 7)
        wood.use("plaster", (0.93, 0.91, 0.85))
        wood.tube(path, radii, 8, caps=False)
        wood.use("plain", (0.2, 0.18, 0.16))
        for _ in range(16):
            t = rng.uniform(0.01, 0.55) ** 1.2
            at = np.array([np.interp(t, np.linspace(0, 1, 7), path[:, k]) for k in range(3)])
            r = float(np.interp(t, np.linspace(0, 1, 7), radii)) + 0.004
            with wood.at(*at, turn=rng.uniform(0, 360)):
                wood.turned([(r, -rng.uniform(0.012, 0.035)), (r, rng.uniform(0.012, 0.035))], 6, 0.0,
                            rng.uniform(40, 130))
        for i in range(8):
            y = high * tall * (0.36 + 0.6 * (i + 0.5) / 8)
            a = i * TURN + turn
            out = high * 0.17 * math.sin(math.pi * (0.25 + 0.68 * (i + 0.5) / 8))
            foot = np.array((s * (0.12 + lean * y), y, c * (0.12 + lean * y)))
            at = foot + np.array((math.sin(a) * out, 0.1, math.cos(a) * out))
            clumps.append((at, high * rng.uniform(0.085, 0.115)))
            wood.use("bark", (0.9, 0.8, 0.75))
            wood.tube([foot - (0.0, 0.5, 0.0), at], [0.035, 0.01], 4, caps=False)
    middle = np.array((0.0, high * 0.64, 0.0))
    size = np.array((high * 0.27, high * 0.36, high * 0.27))
    _cloud(leaves, clumps, middle, size, cards, high * 0.09, high * 0.14, (0.3, 0.5, 0.25))


def _hanging(kit, top, out, long, wide, looks, open_, sway):
    """A strand of a willow: the twig of the fir, hung up by its thick end."""
    way = unit(np.array((out[2], 0.0, -out[0])) + sway)
    tx, ty = FIR % 2, FIR // 2
    e = 0.004
    steps = ((0.0, 0.0), (0.45, 0.16), (1.0, 0.1))
    points, uv = [], []
    for t, push in steps:
        at = top + np.array((0.0, -long * t, 0.0)) + out * push * long
        half = way * wide * 0.5
        points += [at - half, at + half]
        u = e + (1 - 2 * e) * t
        uv += [((tx + u) / 2, 1.0 - (ty + 1 - v) / 2) for v in (0.14, 0.86)]
    kit.metres = 1.0
    kit.paint = tuple((unit(looks) * 0.5 + 0.5) ** 2)
    kit.layer, kit.by = int(kit.rng.integers(6, 16)), 0
    faces = [[0, 1, 3, 2], [2, 3, 5, 4]]
    kit.add(points, faces, [uv[i] for f in faces for i in f])
    kit.open += [open_, open_ * 0.94]


def willow(wood, leaves, high=8.4, strands=300):
    """A weeping willow whose strands reach down to the water."""
    rng = wood.rng
    leaves.open = []
    wood.density = 0.0
    wood.use("bark", (1.0, 0.95, 0.85))
    wood.tube([(0.0, -0.3, 0.0), (0.0, 0.1, 0.0), (0.12, 1.0, 0.0), (0.3, 2.3, 0.05), (0.35, 3.6, 0.0)],
              [0.66, 0.46, 0.36, 0.33, 0.24], 10)
    tops = []
    for i in range(11):
        a = i * TURN
        r = high * (0.16 + 0.2 * math.sqrt((i + 0.5) / 11))
        at = np.array((0.35 + math.sin(a) * r, high * (0.95 - 0.19 * (i + 0.5) / 11), math.cos(a) * r))
        tops.append(at)
        start = np.array((0.33, 2.6 + 0.1 * (i % 4), 0.0))
        knee = start * 0.55 + at * 0.45 + np.array((0.0, 0.7, 0.0))
        wood.tube([start, knee, at], [0.14, 0.08, 0.02], 5, caps=False)
    for i in range(strands):
        base = tops[i % len(tops)]
        d = unit(rng.normal(size=3) * (1.0, 0.45, 1.0))
        top = base + d * high * rng.uniform(0.04, 0.17)
        out = np.array((top[0] - 0.35, 0.0, top[2]))
        far = float(np.linalg.norm(out)) / (high * 0.45)
        out = unit(out)
        # Those outside hang lowest.
        long = min(top[1] - 0.5, high * rng.uniform(0.3, 0.5) * (0.6 + 0.6 * far))
        looks = unit(out * 0.9 + np.array((0.0, 0.45, 0.0)) + d * 0.35)
        _hanging(leaves, top, out, long, high * rng.uniform(0.085, 0.13), looks,
                 float(np.clip(0.3 + 0.6 * far ** 1.5, 0.2, 1.0)), rng.normal(size=3) * (0.5, 0.0, 0.5))
    # A cap of twigs over it all.
    middle = np.array((0.35, high * 0.74, 0.0))
    size = np.array((high * 0.42, high * 0.28, high * 0.42))
    _cloud(leaves, [(t, high * 0.1) for t in tops], middle, size, 110, high * 0.1, high * 0.15, (0.35, 0.5, 0.25))


def _branch(leaves, base, way, long, wide, open_, looks, roll=0.0):
    """A branch of a fir from `base` along `way`. One that has rolled over is
    seen from the side too."""
    side = unit(np.cross(way, (0, 1, 0)))
    side = side * math.cos(roll) + np.cross(side, way) * math.sin(roll)
    e, half = 0.004, wide * 0.5
    tx, ty = FIR % 2, FIR // 2
    points = [base - side * half, base - side * half + way * long, base + side * half + way * long, base + side * half]
    uv = [((tx + u) / 2, 1.0 - (ty + 1 - v) / 2) for u, v in ((e, e), (1 - e, e), (1 - e, 1 - e), (e, 1 - e))]
    leaves.metres = 1.0
    leaves.paint = tuple((unit(looks) * 0.5 + 0.5) ** 2)
    leaves.layer, leaves.by = int(leaves.rng.integers(0, 16)), 0
    leaves.add(points, [[0, 1, 2, 3]], uv)
    leaves.open.append(float(np.clip(open_, 0.0, 1.0)))


def spruce(wood, leaves, high=12.0, rings=27):
    """A tall spruce: branches that sink and lift their tips, close together."""
    rng = wood.rng
    leaves.open = []
    wood.density = 0.0
    wood.use("bark", (1.0, 0.9, 0.82))
    wood.tube([(0, -0.3, 0), (0, 0.5, 0), (0, high * 0.5, 0), (0, high * 0.98, 0)], [0.27, 0.2, 0.12, 0.015], 8)
    for i in range(rings):
        t = i / (rings - 1)
        y = high * (0.1 + 0.86 * t)
        long = high * 0.245 * (1 - t) ** 0.8 + 0.3
        around = max(5, round(13 * (1 - 0.6 * t)))
        for k in range(around):
            a = k * 2 * math.pi / around + i * 1.3 + rng.uniform(-0.18, 0.18)
            out = np.array((math.sin(a), 0.0, math.cos(a)))
            drop = -0.42 + 0.62 * t + rng.uniform(-0.1, 0.1)
            way = unit(out + np.array((0.0, drop, 0.0)))
            reach = long * rng.uniform(0.86, 1.1)
            looks = out * 0.85 + np.array((0.0, 0.55, 0.0))
            _branch(leaves, np.array((0.0, y + rng.uniform(-0.15, 0.15), 0.0)), way, reach, reach * 0.8,
                    0.34 + 0.5 * t, looks, rng.choice((-1, 1)) * rng.uniform(0.3, 0.85))


def pine(wood, leaves, high=11.4, cards=190):
    """A Scots pine: a bare red trunk with flat clouds of needles on top."""
    rng = wood.rng
    leaves.open = []
    wood.density = 0.0
    bend = lambda y: (0.3 * math.sin(y * 0.42), y, 0.22 * math.sin(y * 0.33 + 1.0))
    wood.use("bark", (1.0, 0.86, 0.74))
    wood.tube([bend(y) for y in (-0.3, 0.4, 2.0, 3.6)], [0.3, 0.23, 0.19, 0.175], 9, caps=False)
    wood.use("plain", (0.62, 0.4, 0.28))
    wood.tube([bend(y) for y in (3.6, 5.6, 7.6, 9.4, high * 0.95)], [0.175, 0.15, 0.115, 0.07, 0.02], 8, caps=False)
    clouds = []
    for i in range(9):
        t = (i + 0.5) / 9
        y = high * (0.56 + 0.42 * t)
        a = i * TURN
        out = high * 0.19 * (1.0 - t) ** 0.6 + 0.2
        foot = np.array(bend(y - 0.7))
        at = np.array(bend(y)) + np.array((math.sin(a) * out, 0.0, math.cos(a) * out))
        wood.use("plain", (0.5, 0.34, 0.25))
        wood.tube([foot, foot * 0.5 + at * 0.5 + (0.0, -0.1, 0.0), at], [0.07, 0.05, 0.015], 5, caps=False)
        clouds.append((at, high * rng.uniform(0.1, 0.135)))
    for i in range(cards):
        at, r = clouds[i % len(clouds)]
        a = rng.uniform(0, 6.28)
        out = np.array((math.sin(a), 0.0, math.cos(a)))
        up = rng.uniform(-0.1, 0.75)
        way = unit(out + np.array((0.0, up, 0.0)))
        base = at + np.array((0.0, rng.uniform(-0.2, 0.25) * r, 0.0)) + out * r * rng.uniform(0.0, 0.35)
        _branch(leaves, base, way, r * rng.uniform(0.8, 1.15), r * rng.uniform(0.7, 0.95), 0.5 + 0.4 * up,
                out * 0.6 + np.array((0.0, 0.25 + up, 0.0)), rng.uniform(-0.7, 0.7))


def shrub(leaves, high=1.5, cards=170):
    """A shrub without a trunk to be seen: it stands in the grass."""
    rng = leaves.rng
    leaves.open = []
    # Half a ball that lies on the grass, full down to its foot.
    middle = np.array((0.0, high * 0.1, 0.0))
    size = np.array((high * 0.68, high * 0.86, high * 0.66))
    clumps = []
    for i in range(16):
        a = i * TURN
        up = 0.95 - 0.88 * (i + 0.5) / 16
        flat = math.sqrt(1 - up * up)
        clumps.append((middle + np.array((math.sin(a) * flat, up, math.cos(a) * flat)) * size * 0.68, high * 0.25))
    _cloud(leaves, clumps, middle, size, cards, high * 0.19, high * 0.3, (0.34, 0.36, 0.3))


## Name, maker: pairs of wood and leaves.
TREES = (("Oak", oak), ("Birch", birch), ("Willow", willow), ("Spruce", spruce), ("Pine", pine))
