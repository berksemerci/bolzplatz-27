# SPDX-License-Identifier: GPL-2.0-or-later
"""What grows in the allotments, plant by plant, and the fruit tree. The
plants stand in many copies and are drawn like tufts of grass: their paint
holds what shade there is between their leaves. Each stands on the origin.
Imported by allotments.py."""
import math

import numpy as np

import crowns
import planting
from kit import unit
from planting import TURN, bloom, cup, leaf, start, stem, tint


def _tones(k, low, top):
    return tuple(t * k for t in low), tuple(t * k for t in top)


def blade(kit, foot, way, long, wide, rise, tone, dull=0.7, droop=0.25):
    """A small leaf folded along its rib, one half of it in the shade of the
    other."""
    foot = np.asarray(foot, dtype=float)
    flat = math.sqrt(max(0.0, 1.0 - min(rise, 0.999) ** 2))
    out = np.array((math.sin(way) * flat, rise, math.cos(way) * flat))
    side = np.array((math.cos(way), 0.0, -math.sin(way))) * wide * 0.5
    belly, tip = foot + out * long * 0.5 + (0.0, wide * 0.12, 0.0), foot + out * long - (0.0, droop * long, 0.0)
    for s, k in ((1, 1.0), (-1, dull)):
        tint(kit, tuple(t * k for t in tone), 0.05)
        kit.add([foot, belly + side * s, tip], [[0, 1, 2] if s > 0 else [0, 2, 1]], [(0, 0)] * 3)


def eye(kit, at, r, tone, heart=None, sides=5, way=(0.0, 0.9, 0.5)):
    """A small open flower that looks along `way`: to the sky and a little to
    the camera."""
    a = np.arange(sides) / sides * 2 * math.pi + kit.rng.uniform(0, 6)
    way = unit(way)
    side = unit(np.cross((0.0, 0.0, 1.0) if abs(way[2]) < 0.9 else (0.0, 1.0, 0.0), way))
    ring = np.asarray(at) + np.outer(np.sin(a), side * r) + np.outer(np.cos(a), np.cross(side, way) * r)
    tint(kit, tone, 0.07)
    kit.add(ring, [list(range(sides))], [(0, 0)] * sides)
    if heart:
        tint(kit, heart)
        kit.add((ring - at) * 0.4 + at + (0.0, 0.012, 0.006), [list(range(sides))], [(0, 0)] * sides)


def _round(kit, at, r, tone, high=1.0, sides=7, rings=4):
    """A fruit."""
    tint(kit, tone, 0.06)
    with kit.at(*at):
        kit.turned([(r * math.cos(a), r * high * math.sin(a)) for a in np.linspace(-1.4, math.pi / 2, rings)], sides)


def cabbage(kit):
    """A head in a collar of wide leaves, grey like all cabbage."""
    start(kit)
    for i in range(8):
        a, k = i * TURN, kit.between(0.85, 1.1)
        leaf(kit, (math.sin(a) * 0.04, 0.03, math.cos(a) * 0.04), a, 0.34 * k, 0.27 * k, 0.5, 0.55,
             *_tones(k, (0.27, 0.39, 0.34), (0.5, 0.64, 0.54)))
    for i in range(5):
        a = i * TURN + 1.0
        blade(kit, (math.sin(a) * 0.05, 0.07, math.cos(a) * 0.05), a, 0.26, 0.26, 0.82, (0.58, 0.72, 0.56), 0.8)
    _round(kit, (0.0, 0.17, 0.0), 0.12, (0.68, 0.8, 0.6), 0.9, 6, 3)


def lettuce(kit):
    start(kit)
    for i in range(7):
        a = i * TURN
        leaf(kit, (math.sin(a) * 0.03, 0.02, math.cos(a) * 0.03), a, 0.2, 0.19, 0.42, 0.45, (0.42, 0.56, 0.24),
             (0.68, 0.84, 0.4))
    for i in range(9):
        a, t = i * TURN + 0.5, i / 9
        blade(kit, (math.sin(a) * 0.03, 0.05 + 0.03 * t, math.cos(a) * 0.03), a, 0.16 - 0.04 * t, 0.14, 0.65 + 0.3 * t,
              (0.76 + 0.1 * t, 0.9 + 0.04 * t, 0.46 + 0.1 * t), 0.84, 0.1)


def leek(kit):
    start(kit)
    tint(kit, (0.82, 0.86, 0.72))
    kit.turned([(0.024, -0.02), (0.022, 0.13)], 4)
    for i in range(7):
        side = 1 if i % 2 else -1
        t = i / 7
        leaf(kit, (0.0, 0.1 + 0.03 * i * 0.5, 0.0), side * 1.35 + kit.between(-0.25, 0.25), 0.5 - 0.1 * t, 0.055,
             0.72 + 0.2 * t, 0.9 - 0.5 * t,
             (0.3, 0.44, 0.38), (0.52, 0.68, 0.56))


def carrot(kit):
    """A feathery tuft on a shoulder of orange."""
    start(kit)
    for i in range(8):
        a, rise = i * TURN, kit.between(0.72, 0.96)
        out, high = math.sqrt(1 - rise * rise), 0.34
        top = np.array((math.sin(a) * out * high, rise * high, math.cos(a) * out * high))
        stem(kit, (0, 0, 0), top * 0.7, 0.005, (0.42, 0.58, 0.26))
        for k in range(3):
            blade(kit, top * (0.44 + 0.2 * k), a + (1.1, -1.1, 0.0)[k], 0.17 - 0.02 * k, 0.06, 0.4, (0.46, 0.64, 0.27),
                  0.72, 0.2)


def potato(kit):
    start(kit)
    for i in range(28):
        a, up = i * TURN, 1.0 - (i + 0.5) / 28
        r = 0.27 * math.sqrt(1 - up * up * 0.85)
        k = 0.72 + 0.35 * up
        blade(kit, (math.sin(a) * r * 0.5, 0.05 + 0.3 * up, math.cos(a) * r * 0.5), a + kit.between(-0.5, 0.5), 0.24,
              0.17,
              kit.between(0.15, 0.55), tuple(t * k for t in (0.36, 0.48, 0.23)), 0.7, 0.3)
    for i in range(4):
        a = i * TURN
        at = (math.sin(a) * 0.13, 0.44 + kit.between(-0.03, 0.03), math.cos(a) * 0.13)
        stem(kit, (at[0] * 0.5, 0.25, at[2] * 0.5), at, 0.006)
        eye(kit, at, 0.04, (0.95, 0.93, 0.95) if i % 2 else (0.78, 0.68, 0.85))


def bean(kit, high=2.15):
    """A pole with a runner bean around it, in flower."""
    start(kit)
    tint(kit, (0.6, 0.48, 0.34))
    kit.box((-0.016, -0.05, -0.016), (0.016, high + 0.12, 0.016), 0.0, 1)
    for i in range(40):
        a, y = i * TURN, 0.08 + (high - 0.15) * (i + kit.between(0, 1)) / 40
        k = 0.7 + 0.35 * y / high
        r = 0.05 + 0.1 * math.sin(math.pi * min(y / high * 0.8 + 0.2, 1.0))
        blade(kit, (math.sin(a) * r, y, math.cos(a) * r), a, 0.24, 0.2, kit.between(-0.1, 0.4),
              tuple(t * k for t in (0.36, 0.52, 0.23)), 0.68, 0.35)
    for i in range(11):
        a, y = i * TURN + 0.6, 0.5 + (high - 0.6) * i / 11
        at = np.array((math.sin(a) * 0.2, y, math.cos(a) * 0.2))
        eye(kit, at, 0.045, (0.88, 0.28, 0.2))
        if i % 2:
            stem(kit, at - (0.0, 0.06, 0.0), at - (0.0, 0.26, 0.0), 0.014, (0.46, 0.62, 0.28))


def strawberry(kit):
    start(kit)
    for i in range(15):
        a, t = i * TURN, i / 15
        out = 0.07 + 0.07 * (1 - t)
        at = (math.sin(a) * out, 0.06 + 0.09 * t, math.cos(a) * out)
        blade(kit, at, a, 0.16, 0.16, 0.25 + 0.4 * t, (0.36, 0.54, 0.24), 0.7, 0.25)
    for i in range(6):
        a = i * 2 * math.pi / 6 + 0.4
        at = (math.sin(a) * 0.2, 0.045, math.cos(a) * 0.2)
        if i % 3 == 2:
            eye(kit, (at[0] * 0.7, 0.16, at[2] * 0.7), 0.034, planting.WHITE, (0.95, 0.78, 0.25))
        else:
            tint(kit, (0.85, 0.16, 0.14), 0.08)
            with kit.at(*at):
                kit.turned([(0.0, -0.045), (0.032, 0.0), (0.0, 0.025)], 4)


def sunflower(kit, high=2.05):
    """Its flower looks to positive z."""
    start(kit)
    tint(kit, (0.42, 0.55, 0.26))
    kit.tube([(0.0, -0.05, 0.0), (0.02, high * 0.6, 0.0), (0.0, high - 0.06, 0.03)], [0.025, 0.021, 0.017], 5,
             caps=False)
    for i in range(10):
        a, t = i * TURN, i / 10
        leaf(kit, (0.01, 0.22 + high * 0.68 * t, 0.0), a, 0.42 - 0.14 * t, 0.3 - 0.1 * t, 0.35, 0.85,
             *_tones(0.8 + 0.25 * t, (0.25, 0.37, 0.16), (0.44, 0.6, 0.27)))
    at = np.array((0.0, high, 0.05))
    way, up = unit((0.0, -0.22, 1.0)), unit((0.0, 1.0, 0.22))
    for ring, (count, long) in enumerate(((13, 0.25), (11, 0.19))):
        for i in range(count):
            a = (i + 0.5 * ring) / count * 2 * math.pi
            out = np.array((math.cos(a), 0.0, 0.0)) + up * math.sin(a)
            side = np.cross(way, out) * 0.045
            base, tip = at + out * 0.09 + way * 0.015 * ring, at + out * long + way * 0.03 * (1 + ring)
            belly = (base + tip) / 2 + way * 0.02
            tint(kit, (0.97, 0.76, 0.2) if ring else (0.93, 0.64, 0.13), 0.06)
            kit.add([base, belly + side, tip, belly - side], [[0, 1, 2, 3]], [(0, 0)] * 4)
    a = np.arange(9) / 9 * 2 * math.pi
    rim = at + np.outer(np.cos(a), (0.115, 0, 0)) + np.outer(np.sin(a), up * 0.115) + way * 0.035
    inner = at + np.outer(np.cos(a), (0.055, 0, 0)) + np.outer(np.sin(a), up * 0.055) + way * 0.055
    tint(kit, (0.34, 0.21, 0.12))
    kit.add([*rim, *inner], [[k, (k + 1) % 9, (k + 1) % 9 + 9, k + 9] for k in range(9)], [(0, 0)] * 36)
    tint(kit, (0.5, 0.36, 0.17))
    kit.add(inner, [list(range(9))], [(0, 0)] * 9)


def _flowering(kit, high, wide, leaves, flowers, r, tones, top, full):
    """A bush of a border, its flowers all around its upper half."""
    start(kit)
    for i in range(leaves):
        a, up = i * TURN, 1.0 - (i + 0.5) / leaves
        out = wide * math.sqrt(max(0.1, 1.0 - up * up * 0.9))
        k = 0.66 + 0.4 * up
        blade(kit, (math.sin(a) * out * 0.6, high * (0.06 + 0.72 * up), math.cos(a) * out * 0.6),
              a + kit.between(-0.6, 0.6),
              0.24, 0.14, kit.between(0.2, 0.65), tuple(t * k for t in top), 0.66, 0.3)
    for i in range(flowers):
        a, up = i * TURN + 0.5, 0.98 - 0.62 * (i + 0.5) / flowers
        out = wide * math.sqrt(max(0.04, 1.0 - up * up)) * 1.05
        at = np.array((math.sin(a) * out, high * (0.16 + 0.84 * up), math.cos(a) * out))
        way = unit((math.sin(a) * out * 2, 0.8, math.cos(a) * out * 2 + 0.25))
        stem(kit, at * (0.6, 0.7, 0.6), at, 0.007)
        tone = tones[i % len(tones)]
        size = r * kit.between(0.85, 1.15)
        if full:
            bloom(kit, at, way, size, tuple(t * 0.9 for t in tone))
            eye(kit, at + way * size * 0.5, size * 0.42, tuple(min(t * 1.08, 1.0) for t in tone))
            continue
        # A head of many small flowers over the shade between them.
        tint(kit, tuple(t * 0.68 for t in tone), 0.05)
        with kit.at(*at):
            kit.turned([(size * 1.1, -size * 0.3), (0.0, size * 0.6)], 5)
        for k in range(7):
            b_, low = k * TURN, math.sqrt((k + 0.3) / 7)
            out_ = np.array((math.sin(b_) * low, 0.78 - 0.75 * low * low, math.cos(b_) * low))
            eye(kit, at + out_ * size * 1.15, size * 0.56, tuple(min(t * kit.between(0.9, 1.1), 1.0) for t in tone),
                way=out_ + (0.0, 0.1, 0.1))


def dahlia(kit):
    _flowering(kit, 0.95, 0.33, 34, 12, 0.088, ((0.86, 0.3, 0.2), (0.95, 0.56, 0.24), (0.9, 0.42, 0.22)),
               (0.36, 0.49, 0.24), True)


def phlox(kit):
    _flowering(kit, 0.72, 0.31, 28, 9, 0.07, (planting.ROSE, planting.WHITE, (0.82, 0.5, 0.72), planting.LILAC),
               (0.42, 0.57, 0.31), False)


def pumpkin(kit):
    """A vine with leaves like plates, and what hides under them."""
    start(kit)
    for i in range(13):
        a, out = i * TURN, 0.18 + 0.56 * math.sqrt((i + 0.5) / 13)
        x, z = math.sin(a) * out, math.cos(a) * out * 0.8
        high = kit.between(0.22, 0.36)
        stem(kit, (x * 0.8, 0.0, z * 0.8), (x, high, z), 0.012)
        k = kit.between(0.82, 1.1)
        # Five lobes, folded along the rib in the middle.
        for s, dull in ((1, 1.0), (-1, 0.76)):
            ring = [(x + math.sin(a + s * b_) * r * 0.22 * k, high + 0.05 * math.sin(b_) - 0.05 * r * (b_ < 1.0),
                     z + math.cos(a + s * b_) * r * 0.22 * k)
                    for b_, r in ((0.0, 1.0), (0.42, 0.74), (0.95, 0.98), (1.45, 0.72), (2.05, 0.9), (3.0, 0.36))]
            tint(kit, (0.36 * k * dull, 0.51 * k * dull, 0.24 * k * dull), 0.05)
            faces = [[0, 1 + j, 2 + j] if s > 0 else [0, 2 + j, 1 + j] for j in range(5)]
            kit.add([(x, high, z), *ring], faces, [(0, 0)] * 15)
    for x, z, r in ((0.34, 0.5, 0.19), (-0.42, 0.34, 0.14)):
        gourd(kit, (x, 0.0, z), r, sides=10, rings=4)
    bloom(kit, (-0.1, 0.34, 0.5), (0.0, 1.0, 0.5), 0.07, (0.97, 0.75, 0.25))


def gourd(kit, at, r, tone=(0.93, 0.5, 0.15), flat=0.72, sides=12, rings=5):
    """A ribbed pumpkin that sits on `at`."""
    rows = []
    for a in np.linspace(-1.25, 1.35, rings):
        row = []
        for j in range(sides):
            b_ = j / sides * 2 * math.pi
            out = r * math.cos(a) * (1.0 if j % 2 else 0.9)
            row.append((at[0] + math.sin(b_) * out, at[1] + r * flat * (0.94 + math.sin(a)),
                        at[2] + math.cos(b_) * out))
        rows.append(row)
    tint(kit, tone, 0.07)
    kit.surface(rows, closed_u=True)
    top = at[1] + r * flat * 1.9
    tint(kit, (0.46, 0.5, 0.26))
    kit.tube([(at[0], top - 0.02, at[2]), (at[0] + r * 0.1, top + r * 0.28, at[2] + r * 0.05)], [r * 0.13, r * 0.09], 5)


def maize(kit, high=1.75):
    start(kit)
    stem(kit, (0.0, -0.03, 0.0), (0.02, high, 0.0), 0.02, (0.48, 0.6, 0.28))
    stem(kit, (0.0, -0.03, 0.02), (0.02, high, 0.0), 0.02, (0.4, 0.52, 0.24))
    for i in range(10):
        t = i / 10
        a = (1.57 if i % 2 else -1.57) + kit.between(-0.6, 0.6)
        leaf(kit, (0.01, 0.12 + high * 0.72 * t, 0.0), a, 0.72 - 0.2 * t, 0.085, 0.62 + 0.15 * t, 1.15,
             *_tones(0.8 + 0.25 * t, (0.28, 0.42, 0.16), (0.48, 0.66, 0.28)))
    for i in range(5):
        a = i * TURN
        stem(kit, (0.02, high - 0.08, 0.0), (0.02 + math.sin(a) * 0.13, high + 0.2 - 0.02 * i, math.cos(a) * 0.13),
             0.012, (0.8, 0.7, 0.42))
    for s, y in ((1, 0.85), (-1, 0.7)):
        tint(kit, (0.62, 0.74, 0.36))
        with kit.at(s * 0.06, y, 0.04, roll=-s * 20):
            kit.turned([(0.0, -0.13), (0.04, -0.06), (0.036, 0.06), (0.0, 0.14)], 5)
        stem(kit, (s * 0.1, y + 0.1, 0.05), (s * 0.15, y + 0.2, 0.08), 0.02, (0.7, 0.4, 0.24))


def rhubarb(kit):
    start(kit)
    for i in range(11):
        a, t = i * TURN, i / 11
        out, high = 0.34 - 0.12 * t, 0.26 + 0.2 * t
        at = np.array((math.sin(a) * out, high, math.cos(a) * out))
        tint(kit, (0.78, 0.26, 0.24), 0.1)
        side = np.array((math.cos(a), 0.0, -math.sin(a))) * 0.018
        foot = at * (0.15, 0.0, 0.15)
        kit.add([foot - side, foot + side, at + side, at - side], [[0, 1, 2, 3]], [(0, 0)] * 4)
        leaf(kit, at * 0.96, a, 0.38, 0.36, 0.3, 0.75, (0.25, 0.38, 0.17), (0.45, 0.63, 0.29))


def meadow(kit):
    """Long grass with poppies, daisies and cornflowers in it."""
    start(kit)
    for i in range(20):
        a, r = i * TURN, 0.2 * math.sqrt(i / 20)
        x, z = math.sin(a) * r, math.cos(a) * r
        way, long = a + kit.between(-0.8, 0.8), kit.between(0.32, 0.6)
        stem(kit, (x, -0.02, z), (x + math.sin(way) * long * 0.4, long, z + math.cos(way) * long * 0.4), 0.014,
             (0.58, 0.64, 0.33) if i % 3 else (0.42, 0.54, 0.25))
    for i, tone in enumerate(((0.88, 0.24, 0.18), (0.96, 0.95, 0.9), (0.36, 0.44, 0.78), (0.88, 0.24, 0.18))):
        a = i * TURN + 0.7
        at = (math.sin(a) * 0.15, kit.between(0.36, 0.52), math.cos(a) * 0.15)
        stem(kit, (at[0] * 0.6, 0.0, at[2] * 0.6), at, 0.006)
        if i == 1:
            eye(kit, at, 0.045, tone, (0.95, 0.78, 0.25))
        else:
            cup(kit, at, 0.036, 0.045, tone, 4, 1.25)


KINDS = {"Cabbage": cabbage, "Lettuce": lettuce, "Leek": leek, "Carrot": carrot, "Potato": potato, "Bean": bean,
         "Strawberry": strawberry, "Sunflower": sunflower, "Dahlia": dahlia, "Phlox": phlox, "Pumpkin": pumpkin,
         "Maize": maize, "Rhubarb": rhubarb, "Meadow": meadow}
## How far apart the plants of a row stand.
APART = {"Cabbage": 0.52, "Lettuce": 0.38, "Leek": 0.32, "Carrot": 0.34, "Potato": 0.56, "Bean": 0.48,
         "Strawberry": 0.46,
         "Sunflower": 0.56, "Dahlia": 0.68, "Phlox": 0.62, "Pumpkin": 1.35, "Maize": 0.42, "Rhubarb": 0.8}


def fruit_tree(wood, leaves, apples, high=3.7, cards=310):
    """An apple tree as gardens have them: a short trunk, a round crown one
    can reach into, and its apples, which are not there all the year."""
    rng = wood.rng
    leaves.open = []
    wood.density = 0.0
    wood.use("bark", (0.95, 0.9, 0.82))
    fork = np.array((0.06, high * 0.36, 0.0))
    wood.tube([(0.0, -0.1, 0.0), (0.03, 0.12, 0.0), (0.0, high * 0.2, 0.03), fork], [0.19, 0.125, 0.105, 0.1], 8,
              caps=False)
    middle, size = np.array((0.0, high * 0.66, 0.0)), np.array((high * 0.42, high * 0.33, high * 0.42))
    clumps = [(middle + (0.0, high * 0.14, 0.0), high * 0.17)]
    for k in range(7):
        a = k * TURN
        out = np.array((math.sin(a) * size[0] * 0.64, high * 0.06 * math.sin(k * 2.1), math.cos(a) * size[2] * 0.64))
        at = middle + out
        wood.use("bark", (0.95, 0.9, 0.82))
        wood.tube([fork - (0, 0.05, 0), fork * 0.45 + at * 0.55 + (0.0, -0.1, 0.0), at], [0.062, 0.04, 0.016], 5,
                  caps=False)
        clumps.append((at, high * 0.155))
    crowns._cloud(leaves, clumps, middle, size, cards, high * 0.13, high * 0.19, (0.24, 0.52, 0.28))
    start(apples)
    for i in range(18):
        a, up = i * TURN, rng.uniform(-0.75, 0.45)
        flat = math.sqrt(1 - up * up)
        at = middle + np.array((math.sin(a) * flat, up, math.cos(a) * flat)) * size * (0.9, 0.82, 0.9)
        _round(apples, at, 0.062, (0.84, 0.22, 0.17) if i % 3 else (0.86, 0.66, 0.25), 0.92, 5, 3)
