# SPDX-License-Identifier: GPL-2.0-or-later
"""The old tree of the lot, and the tufts of grass and flowers that stand on
its ground. Imported by together.py."""
import math

import numpy as np

import junk
import textures
import trees
from kit import unit

GOLD = 2.399963


def old_tree(wood, leaves, high=9.8, cards=1250):
    """A lime that was here before the houses: a thick trunk, a wide crown,
    and a limb low enough for a tyre on a rope."""
    rng = wood.rng
    leaves.open = []
    wood.density = 0.0
    wood.use("bark")
    wood.tube([(0.0, -0.15, 0.0), (0.02, 0.12, 0.0), (0.05, 0.5, 0.02), (0.08, 1.5, 0.05), (0.0, 2.7, 0.0),
               (-0.12, 4.2, 0.06), (0.0, 6.0, 0.0), (0.1, 7.6, 0.0)],
              [0.62, 0.45, 0.37, 0.33, 0.31, 0.2, 0.12, 0.03], 12)
    # Roots that show.
    for i in range(6):
        a = i * 1.05 + 0.3
        s, c = math.sin(a), math.cos(a)
        wood.tube([(s * 0.25, 0.32, c * 0.25), (s * 0.6, 0.08, c * 0.6), (s * 1.05, -0.08, c * 1.05)],
                  [0.13, 0.09, 0.04], 6, caps=False)
    limb = [(0.05, 2.6, 0.02), (0.8, 3.15, 0.35), (1.9, 3.5, 0.75), (3.0, 3.75, 1.0), (3.9, 4.2, 1.05)]
    wood.tube(limb, [0.2, 0.16, 0.125, 0.09, 0.03], 8, caps=False)
    middle = np.array((0.05, high * 0.64, 0.0))
    size = np.array((high * 0.42, high * 0.34, high * 0.36))
    clumps = [(np.array(limb[-1]) + (0.0, 0.35, 0.0), 1.05)]
    count = 19
    for i in range(count):
        a = i * GOLD + rng.uniform(-0.25, 0.25)
        up = 1.0 - 1.85 * (i + 0.5) / count
        flat = math.sqrt(max(0.0, 1 - up * up))
        at = middle + np.array((math.sin(a) * flat, up, math.cos(a) * flat)) * size * 0.74
        clumps.append((at, high * rng.uniform(0.115, 0.155)))
        start = np.array((0.0, 2.6 + max(at[1] - 3.0, 0.0) * 0.42, 0.0))
        if at[1] > 3.2:
            knee = start * 0.45 + at * 0.55 + np.array((0.0, -0.3, 0.0))
            wood.use("bark")
            wood.tube([start, knee, at], [0.12, 0.07, 0.02], 6, caps=False)
    for i in range(cards):
        at, r = clumps[i % len(clumps)]
        d = unit(rng.normal(size=3))
        place = at + d * r * rng.uniform(0.5, 1.08)
        whole = (place - middle) / size
        far = float(np.linalg.norm(whole))
        looks = unit(d * 0.8 + unit(whole) * 0.75 + np.array((0.0, 0.14, 0.0)))
        shade = np.clip(0.28 + 0.6 * min(far, 1.1) ** 2 + 0.3 * looks[1], 0.16, 1.0)
        trees._card(leaves, place, unit(d + rng.normal(size=3) * 0.55), rng.uniform(1.0, 1.45),
                    int(rng.integers(0, 2)), rng.uniform(0, 6.28), looks, float(shade))
    # The tyre hangs a little out of true, as if somebody has just got off.
    at = np.array((2.35, 3.6, 0.86))
    low = at + np.array((0.12, -2.7, 0.1))
    wood.rope([at + (0.0, 0.12, 0.0), at * 0.5 + low * 0.5, low], 0.016)
    with wood.at(*(low + (0.0, -0.3, 0.09)), tilt=90, turn=28):
        junk.tyre(wood)


# --- what grows on the ground -------------------------------------------------------------------

def _blade(kit, foot, way, lean, long, wide, low, top, short=False):
    """One blade that bends over: two flat pieces, dark at its foot. A `short`
    one is a single triangle."""
    out = np.array((math.sin(way), 0.0, math.cos(way)))
    side = np.array((out[2], 0.0, -out[0])) * wide * 0.5
    knee = foot + np.array((0.0, long * 0.62, 0.0)) + out * long * lean * 0.3
    tip = foot + np.array((0.0, long * (1.0 - lean * 0.45), 0.0)) + out * long * lean
    if short:
        kit.paint = tuple(textures.c(*top))
        kit.add([foot - side, foot + side, tip], [[0, 1, 2]], [(0, 0)] * 3)
        return
    p = [foot - side, foot + side, knee + side * 0.8, knee - side * 0.8]
    kit.paint = tuple(textures.c(*low))
    kit.add(p, [[0, 1, 2, 3]], [(0, 0)] * 4)
    kit.paint = tuple(textures.c(*top))
    kit.add([p[3], p[2], tip], [[0, 1, 2]], [(0, 0)] * 3)


def _leaf(kit, foot, way, rise, long, wide, tone):
    """A flat leaf that lies almost on the ground."""
    out = np.array((math.sin(way), rise, math.cos(way)))
    side = np.array((out[2], 0.0, -out[0])) * wide * 0.5
    a, b = foot + out * long * 0.5, foot + out * long + np.array((0.0, -rise * long * 0.5, 0.0))
    kit.paint = tuple(textures.c(*tone))
    kit.add([foot, a + side, b, a - side], [[0, 1, 2, 3]], [(0, 0)] * 4)


def grass(kit):
    kit.use("plain")
    rng = kit.rng
    for i in range(17):
        a, r = i * GOLD, 0.13 * math.sqrt(i / 17)
        g = rng.uniform(0.85, 1.12)
        dry = rng.random() < 0.25
        top = (0.62 * g, 0.6 * g, 0.36 * g) if dry else (0.44 * g, 0.53 * g, 0.26 * g)
        _blade(kit, np.array((math.sin(a) * r, -0.02, math.cos(a) * r)), a + rng.uniform(-0.6, 0.6),
               rng.uniform(0.35, 1.1), rng.uniform(0.09, 0.19), 0.014, (0.26, 0.32, 0.15), top, True)


def tall(kit):
    """Long grass that has gone to seed."""
    kit.use("plain")
    rng = kit.rng
    for i in range(13):
        a, r = i * GOLD, 0.15 * math.sqrt(i / 13)
        g = rng.uniform(0.85, 1.12)
        straw = i % 3 == 0
        top = (0.72 * g, 0.65 * g, 0.42 * g) if straw else (0.5 * g, 0.56 * g, 0.29 * g)
        _blade(kit, np.array((math.sin(a) * r, -0.02, math.cos(a) * r)), a + rng.uniform(-0.7, 0.7),
               rng.uniform(0.2, 0.85), rng.uniform(0.26, 0.52), 0.012, (0.3, 0.35, 0.17), top)


def weed(kit):
    """Broad leaves around a stalk: dock, nettles, and in the beds cabbage."""
    kit.use("plain")
    rng = kit.rng
    for i in range(11):
        a = i * GOLD
        y = 0.02 + 0.026 * i
        g = rng.uniform(0.85, 1.12) * (0.75 + 0.03 * i)
        _leaf(kit, np.array((0.0, y, 0.0)), a, rng.uniform(0.35, 0.8), 0.27 - 0.013 * i, 0.125 - 0.005 * i,
              (0.38 * g, 0.5 * g, 0.26 * g))


def dandelion(kit):
    kit.use("plain")
    rng = kit.rng
    for i in range(6):
        _leaf(kit, np.array((0.0, 0.005, 0.0)), i * 1.05 + 0.2, 0.22, 0.13, 0.04, (0.35, 0.46, 0.22))
    for x, z, high in ((0.03, 0.01, 0.13), (-0.04, 0.05, 0.1)):
        _blade(kit, np.array((x * 0.4, 0.0, z * 0.4)), rng.uniform(0, 6), 0.05, high, 0.008,
               (0.45, 0.52, 0.3), (0.5, 0.55, 0.32))
        kit.paint = tuple(textures.c(0.95, 0.77, 0.16))
        ring = [(x * 0.4 + math.sin(a) * 0.024, high + 0.004, z * 0.4 + math.cos(a) * 0.024)
                for a in np.arange(6) / 6 * 2 * math.pi]
        kit.add([*ring, (x * 0.4, high + 0.014, z * 0.4)], [[k, (k + 1) % 6, 6] for k in range(6)],
                [(0, 0)] * 18)


def daisy(kit):
    """Daisies between clover."""
    kit.use("plain")
    rng = kit.rng
    for i in range(7):
        a, r = i * GOLD, 0.05 + 0.02 * i
        at = np.array((math.sin(a) * r, 0.012, math.cos(a) * r))
        for k in range(3):
            _leaf(kit, at, a + k * 2.094, 0.15, 0.036, 0.034, (0.34, 0.5, 0.27))
    for i in range(3):
        a = i * 2.2 + rng.uniform(0, 1)
        x, z, high = math.sin(a) * 0.07, math.cos(a) * 0.07, rng.uniform(0.05, 0.09)
        for radius, y, tone in ((0.021, high, (0.94, 0.93, 0.88)), (0.008, high + 0.004, (0.93, 0.75, 0.2))):
            kit.paint = tuple(textures.c(*tone))
            kit.add([(x + math.sin(b) * radius, y, z + math.cos(b) * radius) for b in np.arange(6) / 6 * 2 * math.pi],
                    [list(range(6))], [(0, 0)] * 6)
        _blade(kit, np.array((x, 0.0, z)), a, 0.02, high, 0.006, (0.4, 0.48, 0.26), (0.4, 0.48, 0.26))


TUFTS = {"Grass": grass, "Tall": tall, "Weed": weed, "Dandelion": dandelion, "Daisy": daisy}
