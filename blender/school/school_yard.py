# SPDX-License-Identifier: GPL-2.0-or-later
"""What stands on the schoolyard: climbing frames, swings and a slide on sand,
beams to balance on, a tree with a bench around it, a fountain to drink from,
stands full of bicycles, the school garden, the wall to the street, the flag.
Imported by school_gathered.py."""
import math

import numpy as np

import afloat
import flat_shops as shops
import homes
import school_house as house
import school_plan as p

STEEL = (0.66, 0.7, 0.7)
WHITE = (0.92, 0.91, 0.87)
OAK = (0.64, 0.52, 0.39)
RED, YELLOW, BLUE, GREEN = (0.72, 0.36, 0.29), (0.88, 0.7, 0.34), (0.36, 0.52, 0.62), (0.42, 0.57, 0.42)
## Coats of children: none of them loud.
COATS = [(0.42, 0.52, 0.62), (0.72, 0.44, 0.34), (0.84, 0.7, 0.4), (0.46, 0.58, 0.44), (0.62, 0.46, 0.56)]


def _leaf(kit, ring):
    """Something thin that one sees from both sides."""
    turn = list(range(len(ring)))
    # Apart by a hair: where they touch, no light would reach them.
    for side in (ring, [(x, y, z - 0.012) for x, y, z in ring[::-1]]):
        kit.add(side, [turn], [(q[0] + q[2], q[1]) for q in side])


# --- to climb on ----------------------------------------------------------------------------------

def cube(kit, across=4, deep=3, high=4, cell=0.72):
    """A jungle gym: cells of tubes, one corner of it higher than the rest."""
    top = lambda i, k: high if i < 2 and k < deep else high - 1 - (i > across - 1)
    x = lambda i: (i - across / 2) * cell
    z = lambda k: (deep / 2 - k) * cell
    for i in range(across + 1):
        for k in range(deep + 1):
            kit.use("steel", BLUE if (i + k) % 2 else RED)
            kit.tube([(x(i), 0.0, z(k)), (x(i), top(i, k) * cell + 0.05, z(k))], 0.024, 5)
    for j in range(1, high + 1):
        kit.use("steel", [YELLOW, BLUE, YELLOW, RED][(j - 1) % 4])
        for k in range(deep + 1):
            reach = [i for i in range(across + 1) if top(i, k) >= j]
            if len(reach) > 1:
                kit.tube([(x(reach[0]), j * cell, z(k)), (x(reach[-1]), j * cell, z(k))], 0.02, 5)
        for i in range(across + 1):
            reach = [k for k in range(deep + 1) if top(i, k) >= j]
            if len(reach) > 1:
                kit.tube([(x(i), j * cell, z(reach[0])), (x(i), j * cell, z(reach[-1]))], 0.02, 5)


def globe(kit, r=1.7):
    """Half a globe of bent tubes."""
    for i in range(5):
        a = math.pi * i / 5
        kit.use("steel", [GREEN, YELLOW][i % 2])
        kit.tube([(math.cos(a) * math.cos(t) * r, math.sin(t) * r, math.sin(a) * math.cos(t) * r)
                  for t in np.linspace(0, math.pi, 13)], 0.024, 5)
    for k, t in enumerate((0.28, 0.62, 1.0)):
        kit.use("steel", RED if k % 2 else BLUE)
        kit.tube([(math.cos(a) * math.cos(t) * r, math.sin(t) * r, math.sin(a) * math.cos(t) * r)
                  for a in np.linspace(0, 2 * math.pi, 21)[:-1]], 0.02, 5, closed=True)


def bars(kit):
    """Three bars to turn somersaults on, each higher than the last."""
    x = -1.9
    for wide, high in ((1.15, 0.85), (1.25, 1.2), (1.4, 1.65)):
        kit.use("timber", OAK)
        for px in (x, x + wide):
            kit.box((px - 0.05, 0.0, -0.05), (px + 0.05, high + 0.12, 0.05), 0.0, 1)
        kit.use("steel", STEEL)
        kit.tube([(x, high, 0.0), (x + wide, high, 0.0)], 0.02, 6)
        x += wide


def swings(kit):
    """Three swings under a bar, one of them still moving."""
    kit.use("steel", RED)
    for x in (-2.6, 2.6):
        for z in (-0.95, 0.95):
            kit.tube([(x, 0.0, z), (x, 2.5, 0.0)], 0.04, 6)
        kit.tube([(x, 1.1, -0.53), (x, 1.1, 0.53)], 0.026, 5)
    kit.tube([(-2.75, 2.5, 0.0), (2.75, 2.5, 0.0)], 0.045, 6)
    for x, lean in ((-1.6, 0.0), (0.0, -0.3), (1.6, 0.05)):
        y, z = 2.5 - 2.0 * math.cos(lean), 2.0 * math.sin(lean)
        kit.use("iron", (0.72, 0.72, 0.7))
        for s in (-0.23, 0.23):
            kit.tube([(x + s, 2.5, 0.0), (x + s, y, z)], 0.008, 3, caps=False)
        kit.use("timber", OAK)
        kit.box((x - 0.26, y - 0.03, z - 0.1), (x + 0.26, y, z + 0.1), 0.0, 0)


def slide(kit):
    """A slide of steel with two waves, from a small tower with a roof."""
    kit.use("steel", BLUE)
    for z in (-0.42, 0.42):
        for x in (-0.45, 0.45):
            kit.tube([(x, 0.0, z), (x, 3.0, z)], 0.036, 6)
        kit.tube([(-0.45, 2.45, z), (0.45, 2.45, z)], 0.022, 5)
        kit.tube([(-1.35, 0.0, z * 0.8), (-0.45, 1.85, z * 0.8), (-0.45, 2.5, z * 0.8)], 0.026, 5)
    for i in range(6):
        t = (i + 0.6) / 6.4
        kit.box((-1.35 + 0.9 * t - 0.05, 1.85 * t - 0.015, -0.34), (-1.35 + 0.9 * t + 0.05, 1.85 * t + 0.015, 0.34),
                0.0, 2)
    kit.use("timber", OAK)
    kit.box((-0.48, 1.82, -0.46), (0.48, 1.88, 0.46), 0.0, 0)
    with kit.at(0.0, 2.95, 0.0, turn=45):
        kit.use("plain", (1, 1, 1), "accent")
        kit.turned([(0.88, 0.0), (0.0, 0.62)], 4)
    line = [(0.42, 1.86), (0.9, 1.62), (1.5, 1.1), (2.0, 0.98), (2.6, 0.5), (3.1, 0.34), (3.5, 0.33)]
    kit.use("steel", (0.84, 0.86, 0.86))
    kit.surface([[(x, y + h, z) for x, y in line] for z, h in ((0.3, 0.17), (0.25, 0.0), (-0.25, 0.0), (-0.3, 0.17))])
    kit.use("steel", YELLOW)
    kit.surface([[(x, y - 0.02, z) for x, y in line] for z in (-0.3, 0.3)])
    for z, flip in ((0.305, False), (-0.305, True)):
        kit.surface([[(x, y - 0.03, z) for x, y in line], [(x, y + 0.18, z) for x, y in line]], flip=flip)
    kit.use("steel", BLUE)
    for x, y in ((1.5, 1.08), (3.0, 0.34)):
        kit.tube([(x, 0.0, 0.0), (x, y, 0.0)], 0.03, 5)


def beams(kit):
    """Trunks and a beam to balance on, in a zigzag, and stumps to hop over."""
    for (ax, az), (cx, cz), high in (((-2.4, 0.3), (-0.5, -0.5), 0.34), ((-0.3, -0.5), (1.7, 0.4), 0.46)):
        kit.use("timber", OAK)
        kit.beam((ax, high, az), (cx, high, cz), 0.14, 0.13, 0.0)
        for t in (0.12, 0.88):
            x, z = ax + (cx - ax) * t, az + (cz - az) * t
            kit.box((x - 0.07, 0.0, z - 0.07), (x + 0.07, high - 0.06, z + 0.07), 0.0, 1)
    for i in range(5):
        with kit.at(2.2 + i * 0.52, 0.0, 0.35 - 0.34 * (i % 2)):
            r, high = 0.16 + 0.02 * (i % 3), 0.2 + 0.09 * ((i * 2) % 3)
            kit.use("bark", (0.9, 0.8, 0.7))
            kit.turned([(r + 0.01, 0.0), (r, high)], 9)
            kit.use("timber", (0.86, 0.72, 0.52))
            kit.turned([(r, high), (0.0, high)], 9)


# --- to sit, to drink, to throw things into ---------------------------------------------------------

def round_bench(kit, r=1.35):
    """A bench of eight sides around a tree, and the kerb of its bed."""
    at = lambda i, q: (math.sin(math.radians(45 * i + 22.5)) * q, math.cos(math.radians(45 * i + 22.5)) * q)
    for i in range(8):
        kit.use("timber", OAK).shade(0.06)
        for a, c in ((r, r - 0.13), (r - 0.16, r - 0.29), (r - 0.32, r - 0.45)):
            ring = [at(i, a), at(i + 1, a), at(i + 1, c), at(i, c)]
            kit.solid([(x, 0.43, z) for x, z in ring] + [(x, 0.47, z) for x, z in ring],
                      [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [2, 3, 7, 6]], 0.0)
        x, z = at(i, r - 0.22)
        kit.use("concrete", (0.78, 0.76, 0.71))
        with kit.at(x, 0.0, z, turn=45 * i + 22.5):
            kit.box((-0.05, 0.0, -0.2), (0.05, 0.43, 0.2), 0.0, 1)
    kit.use("earth", (0.9, 0.86, 0.8))
    kit.turned([(r - 0.5, 0.05), (0.0, 0.1)], 12)


def planter(kit, wide=1.9):
    """A trough of washed concrete full of flowers."""
    kit.use("concrete", (0.84, 0.81, 0.75))
    half = wide / 2
    kit.prism([(-half, 0.0), (half, 0.0), (half + 0.05, 0.46), (-half - 0.05, 0.46)], -0.28, 0.28, 0.02)
    with kit.at(0.0, 0.44, 0.0):
        homes.bed(kit, wide - 0.1, 0.46, 0.3, 0.9)


def drinking(kit):
    """A fountain to drink from: a block of stone, a basin, a tap for
    everybody's size, a puddle under it."""
    kit.use("concrete", (0.82, 0.8, 0.74))
    kit.box((-0.3, 0.0, -0.22), (0.3, 0.92, 0.22), 0.03)
    kit.box((-0.62, 0.0, -0.18), (-0.3, 0.55, 0.18), 0.03)
    for x, y in ((0.0, 0.92), (-0.46, 0.55)):
        with kit.at(x, y, 0.0):
            kit.use("steel", (0.78, 0.82, 0.82))
            kit.turned([(0.2, 0.0), (0.2, 0.05), (0.17, 0.05), (0.1, 0.012), (0.0, 0.01)], 12)
            kit.tube([(0.0, 0.0, -0.16), (0.0, 0.14, -0.15), (0.0, 0.16, -0.08)], 0.014, 5)
            # The water that runs all summer.
            kit.use("plain", (0.86, 0.92, 0.94))
            kit.tube([(0.0, 0.15, -0.08), (0.0, 0.2, -0.02), (0.0, 0.12, 0.06), (0.0, 0.02, 0.08)], 0.007, 4)


def ball_lamp(kit, high=3.6):
    """A white ball of glass on a thin post, as lamps were on schoolyards."""
    kit.use("steel", (0.46, 0.53, 0.53))
    kit.turned([(0.075, -0.05), (0.075, 0.7), (0.045, 0.76), (0.036, high - 0.2)], 7)
    with kit.at(0.0, high, 0.0):
        kit.turned([(0.036, -0.2), (0.11, -0.17), (0.11, -0.12), (0.0, -0.12)], 8)
        kit.use("plain", (1.0, 0.96, 0.87), by="lamp")
        kit.turned([(0.1, -0.13), (0.18, -0.05), (0.19, 0.04), (0.13, 0.15), (0.0, 0.19)], 11)


def rack(kit, count, gap=0.62, filled=(), seed=5):
    """A stand for bicycles, a low frame along x, and the bicycles of the
    upper classes in it."""
    rng = np.random.default_rng(seed)
    long = (count - 1) * gap / 2 + 0.3
    kit.use("steel", STEEL)
    for y, z in ((0.08, -0.3), (0.08, 0.3), (0.5, -0.3)):
        kit.tube([(-long, y, z), (long, y, z)], 0.02, 5)
    for i in range(count):
        x = -long + 0.3 + i * gap
        for s in (-0.05, 0.05):
            kit.tube([(x + s, 0.08, 0.3), (x + s, 0.08, -0.3), (x + s, 0.5, -0.3)], 0.009, 3, caps=False)
    paints = [((1, 1, 1), "accent"), ((0.32, 0.42, 0.5), "own"), ((0.66, 0.36, 0.3), "own"), ((0.82, 0.8, 0.74), "own"),
              ((0.38, 0.5, 0.42), "own"), ((0.24, 0.26, 0.28), "own")]
    for i in filled:
        x = -long + 0.3 + i * gap
        with kit.at(x, 0.0, 0.52 + float(rng.uniform(-0.06, 0.06)), turn=90 + float(rng.uniform(-5, 5)),
                    tilt=float(rng.uniform(-6, 6))):
            afloat.bicycle(kit, *paints[int(rng.integers(len(paints)))], basket=bool(rng.random() < 0.4))


def flag(kit, high=7.3):
    """A flag of one colour; its school has no coat of arms."""
    kit.use("concrete", (0.76, 0.74, 0.69))
    kit.box((-0.3, -0.05, -0.3), (0.3, 0.16, 0.3), 0.03)
    kit.use("plain", (0.92, 0.92, 0.89))
    kit.turned([(0.06, 0.1), (0.05, 3.0), (0.032, high)], 8)
    kit.use("steel", (0.88, 0.74, 0.42))
    with kit.at(0.0, high, 0.0):
        kit.turned([(0.0, -0.02), (0.07, 0.05), (0.0, 0.13)], 8)
    kit.use("canvas", (1, 1, 1), "accent", size=0.8)
    wave = lambda u: 0.16 * math.sin(u * 3.4) * min(u, 1.0)
    rows = [[(0.05 + u * 0.95, y - 0.12 * u, wave(u + 0.16 * k)) for u in np.linspace(0.0, 2.1, 9)]
            for k, y in enumerate((high - 1.45, high - 0.8, high - 0.15))]
    kit.surface(rows)
    kit.surface([[(x, y, z - 0.03) for x, y, z in row] for row in rows], flip=True)
    kit.use("rope", (0.9, 0.9, 0.85))
    kit.tube([(0.08, 1.2, 0.0), (0.06, high - 0.1, 0.0)], 0.006, 3, caps=False)


def pupils_things(kit, satchel):
    """Satchels, thrown down by those who play. `satchel`: the one of
    blender/lot/junk.py."""
    tones = [((0.6, 0.42, 0.27), (0.52, 0.35, 0.22)), ((0.4, 0.5, 0.58), (0.32, 0.41, 0.49)),
             ((0.7, 0.4, 0.32), (0.58, 0.32, 0.26)), ((0.45, 0.56, 0.42), (0.37, 0.47, 0.35))]
    for i, (x, z, turn) in enumerate(((0.0, 0.0, 20), (0.66, 0.18, -25), (0.22, -0.62, 75), (-0.62, -0.3, 140))):
        with kit.at(x, 0.0, z, turn=turn):
            satchel(kit, *tones[i])


# --- the garden ---------------------------------------------------------------------------------------

def garden(kit, yard):
    """Beds of the classes between paths, with signs that show what grows
    there, a greenhouse, sticks with beans. `yard`: blender/lot/yard.py."""
    x0, x1, z0, z1 = p.GARDEN
    with kit.at(x1 - 2.2, 0.0, z0 + 4.4):
        glasshouse(kit)
    rows = [(x0 + 0.5, z1 - 2.0, 3.3), (x0 + 4.3, z1 - 2.0, 3.3), (x0 + 0.5, z1 - 4.0, 3.3), (x0 + 4.3, z1 - 4.0, 3.3),
            (x0 + 0.5, z1 - 6.0, 3.3), (x0 + 0.5, z1 - 8.0, 3.3)]
    rng = np.random.default_rng(15)
    kinds = ["flowers", "cabbage", "carrots", "flowers", "sun", "cabbage"]
    signs = ["flower", "sun", "fish", "star", "sun", "bird"]
    for (x, z, wide), kind, sign in zip(rows, kinds, signs):
        kit.use("timber", OAK).shade(0.06)
        for a, c, d, e in ((x, z, x + wide, z + 0.06), (x, z + 1.14, x + wide, z + 1.2), (x, z, x + 0.06, z + 1.2),
                           (x + wide - 0.06, z, x + wide, z + 1.2)):
            kit.box((a, 0.0, c), (d, 0.26, e), 0.0, 0 if d - a > 1 else 2)
        kit.use("earth", (0.9, 0.84, 0.78))
        kit.box((x + 0.05, 0.0, z + 0.05), (x + wide - 0.05, 0.2, z + 1.15), 0.0)
        with kit.at(x + wide / 2, 0.2, z + 0.6):
            if kind == "flowers":
                homes.bed(kit, wide - 0.3, 0.8, 0.34, 0.8)
            elif kind == "sun":
                for i in range(6):
                    _sunflower(kit, -1.4 + i * 0.56, float(rng.uniform(-0.2, 0.2)), float(rng.uniform(0.9, 1.35)))
            elif kind == "cabbage":
                for i in range(6):
                    for dz in (-0.28, 0.28):
                        with kit.at(-1.35 + i * 0.54, 0.0, dz, turn=float(rng.uniform(0, 90))):
                            _cabbage(kit)
            else:
                kit.use("moss", (0.66, 0.95, 0.5)).shade(0.15)
                for i in range(44):
                    px, pz = -1.5 + (i % 15) * 0.21, -0.35 + (i // 15) * 0.34
                    a = float(rng.uniform(0, 6.28))
                    q = [(px, 0.0, pz), (px + math.cos(a) * 0.07, 0.15, pz + math.sin(a) * 0.07),
                         (px + math.cos(a) * 0.05, 0.27, pz + math.sin(a) * 0.05)]
                    _leaf(kit, q)
        # A sign on a stick: what was sown here, as the small ones draw it.
        kit.use("timber", OAK)
        kit.box((x + 0.28, 0.2, z + 1.08), (x + 0.32, 0.72, z + 1.11), 0.0, 1)
        kit.use("plain", (0.95, 0.94, 0.89))
        kit.box((x + 0.06, 0.52, z + 1.11), (x + 0.54, 0.92, z + 1.13), 0.0)
        house.paper(kit, sign, x + 0.3, 0.72, 0.15, z + 1.134, [RED, YELLOW, BLUE][len(sign) % 3])
    for x in (x1 - 3.4, x1 - 2.4, x1 - 1.4):
        with kit.at(x, 0.0, z1 - 6.0):
            yard.wigwam(kit, 1.9)
            homes.bush(kit, 0.3, homes.ROSES[1], 10)
    with kit.at(x0 + 0.9, 0.0, z0 + 1.0, turn=90):
        yard.compost(kit)
    # A can for water, and a barrel that catches the rain.
    with kit.at(x1 - 4.4, 0.0, z0 + 3.4):
        kit.use("timber", (0.5, 0.42, 0.34))
        kit.turned([(0.28, 0.0), (0.34, 0.45), (0.29, 0.9), (0.26, 0.9), (0.26, 0.8), (0.0, 0.8)], 12)
    with kit.at(x0 + 4.0, 0.0, z1 - 2.6, turn=35):
        kit.use("steel", (0.6, 0.68, 0.66))
        kit.turned([(0.0, 0.0), (0.11, 0.0), (0.11, 0.26), (0.0, 0.26)], 10)
        kit.tube([(0.1, 0.06, 0.0), (0.34, 0.3, 0.0)], 0.014, 5)
        kit.tube([(-0.1, 0.06, 0.0), (-0.2, 0.2, 0.0), (-0.04, 0.34, 0.0), (0.06, 0.26, 0.0)], 0.01, 4)
    fence(kit, (x0, z1 - 9.0), (x0, z1), 0.85)
    fence(kit, (x0, z1), (x0 + 3.2, z1), 0.85)
    fence(kit, (x0 + 4.4, z1), (x1, z1), 0.85)


def glasshouse(kit, wide=2.8, deep=3.8, eave=1.6, ridge=2.5):
    """A greenhouse whose panes have gone milky, with what grows behind them
    showing through as green shadows."""
    half = wide / 2
    rng = np.random.default_rng(23)
    kit.use("concrete", (0.72, 0.6, 0.5))
    kit.box((-half - 0.05, 0.0, -deep - 0.05), (half + 0.05, 0.4, 0.05), 0.012, 0)

    def glass(ring, low):
        tone = float(rng.uniform(0.88, 1.04))
        green = 0.75 if low else 0.96
        kit.use("plain", (0.72 * tone * green, 0.84 * tone, 0.82 * tone * green))
        kit.add(ring, [list(range(len(ring)))], [(q[0] + q[2], q[1]) for q in ring])
    columns, bays = 4, 5
    for i in range(columns):
        a, c = -half + wide * i / columns, -half + wide * (i + 1) / columns
        top = lambda x: eave + (ridge - eave) * (1 - abs(x) / half)
        m = 1.0 + 0.12 * (i % 2)
        for z, s in ((0.0, 1), (-deep, -1)):
            glass([(a, 0.4, z), (c, 0.4, z), (c, m, z), (a, m, z)][::s], True)
            glass([(a, m, z), (c, m, z), (c, top(c), z), (a, top(a), z)][::s], False)
    for i in range(bays):
        a, c = -deep * i / bays, -deep * (i + 1) / bays
        for s in (-1, 1):
            x = s * half
            m = 1.0 + 0.14 * ((i + s) % 2)
            glass([(x, 0.4, a), (x, 0.4, c), (x, m, c), (x, m, a)][::s], True)
            glass([(x, m, a), (x, m, c), (x, eave, c), (x, eave, a)][::s], False)
            glass([(x, eave, a), (x, eave, c), (0.0, ridge, c), (0.0, ridge, a)][::s], False)
    kit.use("plain", (0.96, 0.96, 0.93))
    t = 0.022
    for i in range(columns + 1):
        x = -half + wide * i / columns
        kit.box((x - t, 0.4, -0.01), (x + t, eave + (ridge - eave) * (1 - abs(x) / half), 0.03), 0.0, 1)
    for i in range(bays + 1):
        z = -deep * i / bays
        for s in (-1, 1):
            kit.box((s * half - t, 0.4, z - t), (s * half + t, eave, z + t), 0.0, 1)
            kit.beam((s * half, eave + 0.01, z), (0.0, ridge + 0.01, z), 0.035, 0.05, 0.0)
    for x, y in ((-half, eave), (half, eave), (0.0, ridge)):
        kit.box((x - 0.03, y - 0.02, -deep - 0.02), (x + 0.03, y + 0.05, 0.04), 0.0, 2)
    # Its door stands open.
    with kit.at(0.35, 0.4, 0.03, turn=-50):
        kit.box((0.0, 0.0, 0.0), (0.04, 1.5, 0.03), 0.0, 1)
        kit.box((0.62, 0.0, 0.0), (0.66, 1.5, 0.03), 0.0, 1)
        for y in (0.0, 0.7, 1.46):
            kit.box((0.0, y, 0.0), (0.66, y + 0.04, 0.03), 0.0, 0)


def weather_house(kit):
    """The weather station of the upper classes: a white box with slats on
    legs, a glass for the rain, a vane on a pole."""
    white = (0.95, 0.95, 0.92)
    kit.use("plain", white)
    for x in (-0.32, 0.32):
        for z in (-0.24, 0.24):
            kit.box((x - 0.03, 0.0, z - 0.03), (x + 0.03, 1.1, z + 0.03), 0.0, 1)
    kit.use("plain", (0.6, 0.64, 0.62))
    kit.box((-0.35, 1.12, -0.27), (0.35, 1.72, 0.27), 0.0)
    kit.use("plain", white)
    for i in range(7):
        y = 1.12 + i * 0.085
        kit.box((-0.38, y, -0.3), (0.38, y + 0.05, 0.3), 0.0, 0)
    for x in (-0.37, 0.0, 0.37):
        kit.box((x - 0.03, 1.08, 0.28), (x + 0.03, 1.74, 0.315), 0.0, 1)
    kit.box((-0.46, 1.74, -0.38), (0.46, 1.8, 0.38), 0.0, 0)
    kit.use("steel", STEEL)
    kit.tube([(0.95, 0.0, 0.0), (0.95, 2.9, 0.0)], 0.022, 5)
    kit.box((0.62, 2.72, -0.012), (1.22, 2.76, 0.012), 0.0, 0)
    kit.use("plain", (1, 1, 1), "accent")
    kit.prism([(0.5, 2.6), (0.68, 2.72), (0.68, 2.76), (0.5, 2.88)], -0.01, 0.01)
    kit.prism([(1.2, 2.66), (1.36, 2.74), (1.2, 2.82)], -0.01, 0.01)
    kit.use("plain", (0.8, 0.88, 0.88))
    with kit.at(-0.8, 0.0, 0.1):
        kit.turned([(0.05, 0.9), (0.06, 1.25), (0.05, 1.25), (0.0, 0.95)], 8)
        kit.use("timber", OAK)
        kit.box((-0.03, 0.0, -0.03), (0.03, 0.9, 0.03), 0.0, 1)


def milk(kit):
    """The milk of the long break: crates full of small bottles."""
    for i, (x, y, turn) in enumerate(((0.0, 0.0, 4), (0.02, 0.27, -3), (0.56, 0.0, 9))):
        with kit.at(x, y, 0.0, turn=turn):
            kit.use("steel", (0.62, 0.66, 0.66))
            for h in (0.02, 0.2):
                kit.box((-0.22, h, -0.17), (0.22, h + 0.03, 0.17), 0.0, 0)
            for px in (-0.21, 0.21):
                for pz in (-0.16, 0.16):
                    kit.box((px - 0.012, 0.0, pz - 0.012), (px + 0.012, 0.24, pz + 0.012), 0.0, 1)
            if i == 0:
                continue
            for k in range(12):
                if (k * 7 + i) % 11 == 3:
                    continue
                with kit.at(-0.165 + (k % 4) * 0.11, 0.05, -0.11 + (k // 4) * 0.11):
                    kit.use("plain", (0.96, 0.95, 0.91))
                    kit.turned([(0.036, 0.0), (0.036, 0.13), (0.018, 0.18)], 6)
                    kit.use("plain", (1, 1, 1), "accent")
                    kit.turned([(0.022, 0.18), (0.022, 0.2), (0.0, 0.205)], 6)


def gym_things(kit):
    """A vaulting box and mats, carried out of the gym on a fine day."""
    kit.use("timber", (0.78, 0.62, 0.43))
    for i in range(4):
        y, n = 0.1 + i * 0.22, 0.03 * i
        kit.solid([(-0.75 + n, y, -0.38 + n), (0.75 - n, y, -0.38 + n), (0.75 - n, y, 0.38 - n),
                   (-0.75 + n, y, 0.38 - n),
                   (-0.73 + n, y + 0.21, -0.36 + n), (0.73 - n, y + 0.21, -0.36 + n), (0.73 - n, y + 0.21, 0.36 - n),
                   (-0.73 + n, y + 0.21, 0.36 - n)],
                  [[3, 2, 1, 0], [4, 7, 6, 5], [3, 7, 4, 0], [2, 6, 7, 3], [1, 5, 6, 2], [0, 4, 5, 1]], 0.0)
    kit.use("canvas", (0.62, 0.42, 0.28), size=0.6)
    kit.box((-0.66, 0.98, -0.28), (0.66, 1.12, 0.28), 0.04)
    for x, z, turn in ((1.95, 0.05, 2), (-2.0, 0.1, -3)):
        with kit.at(x, 0.0, z, turn=turn):
            kit.use("canvas", (0.42, 0.55, 0.64), size=0.8)
            kit.box((-0.95, 0.0, -0.55), (0.95, 0.09, 0.55), 0.02)
            kit.use("plain", (0.9, 0.88, 0.82))
            for s in (-1, 1):
                kit.box((s * 0.8 - 0.03, 0.03, 0.55), (s * 0.8 + 0.03, 0.06, 0.58), 0.0)


def _sunflower(kit, x, z, high):
    kit.use("moss", (0.6, 0.85, 0.45))
    kit.tube([(x, 0.0, z), (x + 0.03, high, z)], 0.014, 4, caps=False)
    for t, s in ((0.35, 1), (0.55, -1), (0.72, 1)):
        q = [(x, high * t, z), (x + s * 0.12, high * t + 0.07, z + 0.07), (x + s * 0.25, high * t + 0.02, z + 0.04),
             (x + s * 0.12, high * t - 0.02, z - 0.05)]
        _leaf(kit, q)
    with kit.at(x + 0.03, high, z + 0.03, tilt=-12):
        kit.use("plain", (0.92, 0.72, 0.3))
        shops._round(kit, 0.0, 0.0, 0.16, 0.0, 9)
        kit.use("plain", (0.36, 0.25, 0.17))
        shops._round(kit, 0.0, 0.0, 0.075, 0.01, 8)


def _cabbage(kit):
    kit.use("moss", (0.72, 0.98, 0.72)).shade(0.12)
    for i in range(7):
        a = i * 0.9
        q = [(0.0, 0.03, 0.0), (math.cos(a - 0.4) * 0.13, 0.1, math.sin(a - 0.4) * 0.13),
             (math.cos(a) * 0.2, 0.17, math.sin(a) * 0.2), (math.cos(a + 0.4) * 0.13, 0.1, math.sin(a + 0.4) * 0.13)]
        _leaf(kit, q)
    kit.turned([(0.09, 0.02), (0.1, 0.1), (0.0, 0.17)], 7)


# --- to the street ------------------------------------------------------------------------------------

def fence(kit, a, c, high=1.0, paint=WHITE, by="own", gap=0.13):
    """Slats on two rails from a to c, points of x and z."""
    long = math.hypot(c[0] - a[0], c[1] - a[1])
    turn = math.degrees(math.atan2(-(c[1] - a[1]), c[0] - a[0]))
    with kit.at(a[0], 0.0, a[1], turn=turn):
        kit.use("timber", paint, by)
        for y in (high * 0.25, high * 0.75):
            kit.box((0.0, y, -0.02), (long, y + 0.06, 0.0), 0.0, 0)
        for i in range(round(long / gap) + 1):
            x = min(i * gap, long)
            h = high if i % 12 else high + 0.08
            kit.box((x - 0.03, 0.06, 0.0), (x + 0.03, h, 0.022), 0.0, 1)


def street_wall(walls, kit, a, c, rail=0.62):
    """The low wall to the street: brick under a coping, on it a rail of steel
    in the paint of the ground; from a to c, points of x and z."""
    long = math.hypot(c[0] - a[0], c[1] - a[1])
    turn = math.degrees(math.atan2(-(c[1] - a[1]), c[0] - a[0]))
    with walls.at(a[0], 0.0, a[1], turn=turn), kit.at(a[0], 0.0, a[1], turn=turn):
        with walls.light(5.0):
            walls.use("brick", (0.94, 0.76, 0.6))
            for z, flip in ((0.12, False), (-0.12, True)):
                walls.surface([[(0.0, -0.05, z), (long, -0.05, z)], [(0.0, 0.62, z), (long, 0.62, z)]], flip=flip)
            for x, flip in ((0.0, True), (long, False)):
                walls.surface([[(x, -0.05, 0.12), (x, -0.05, -0.12)], [(x, 0.62, 0.12), (x, 0.62, -0.12)]], flip=flip)
        kit.use("concrete", (0.78, 0.76, 0.7))
        kit.box((-0.04, 0.62, -0.17), (long + 0.04, 0.69, 0.17), 0.0, 0)
        if rail <= 0.0:
            return
        kit.use("steel", (1, 1, 1), "accent")
        top = 0.69 + rail
        for y in (0.79, top):
            kit.box((0.0, y - 0.016, -0.012), (long, y + 0.016, 0.012), 0.0, 0)
        for i in range(round(long / 0.28) + 1):
            x = min(i * 0.28, long)
            post = i % 8 == 0
            r = 0.02 if post else 0.008
            kit.box((x - r, 0.66, -r), (x + r, top + (0.06 if post else 0.0), r), 0.0, 1)


def gate(walls, kit, wide=3.4, open_=62):
    """The gate to the street along x, its two wings open."""
    for s in (-1, 1):
        with walls.light(0.0):
            walls.use("brick", (0.94, 0.76, 0.6))
            x = s * (wide / 2 + 0.24)
            walls.box((x - 0.24, 0.0, -0.24), (x + 0.24, 1.55, 0.24), 0.0)
        kit.use("concrete", (0.78, 0.76, 0.7))
        kit.box((x - 0.29, 1.55, -0.29), (x + 0.29, 1.64, 0.29), 0.0)
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        with kit.at(x, 1.8, 0.0):
            kit.turned([(0.06, -0.16), (0.14, -0.06), (0.14, 0.05), (0.0, 0.16)], 9)
        with kit.at(s * wide / 2, 0.0, 0.0, turn=s * open_ if s > 0 else 180 + s * open_):
            kit.use("steel", (1, 1, 1), "accent")
            long = wide / 2 - 0.04
            for y in (0.16, 1.26):
                kit.box((-long, y, -0.018), (0.0, y + 0.04, 0.018), 0.0, 0)
            for i in range(11):
                px = -long * i / 10
                r = 0.018 if i in (0, 10) else 0.009
                kit.box((px - r, 0.1 if i in (0, 10) else 0.18, -r), (px + r, 1.36, r), 0.0, 1)


def goal(kit, wide=7.32, high=2.44):
    """A goal of the sports ground, its net only hinted at."""
    kit.use("plain", (0.94, 0.94, 0.91))
    for x in (-wide / 2, wide / 2):
        kit.tube([(x, 0.0, 0.0), (x, high, 0.0)], 0.06, 6)
        kit.tube([(x, high, 0.0), (x, high - 0.3, -0.9), (x, 0.0, -1.9)], 0.02, 4)
    kit.tube([(-wide / 2, high, 0.0), (wide / 2, high, 0.0)], 0.06, 6)
    kit.use("plain", (0.86, 0.88, 0.86))
    for i in range(13):
        x = -wide / 2 + wide * i / 12
        kit.tube([(x, high, 0.0), (x, high - 0.3, -0.9), (x, 0.0, -1.9)], 0.008, 3, caps=False)
    for y, z in ((high - 0.3, -0.9), (high - 1.1, -1.27), (0.6, -1.6)):
        kit.tube([(-wide / 2, y, z), (wide / 2, y, z)], 0.008, 3, caps=False)


# --- what only some of these grounds have ----------------------------------------------------------------

def pennants(kit):
    """Strings of pennants across the yard, for the day of the school: from
    the roof over the entrance to two lamps, above y 3.2."""
    rng = np.random.default_rng(12)
    paints = [((1, 1, 1), "accent"), ((0.94, 0.92, 0.86), "own"), (BLUE, "own"), ((1, 1, 1), "accent"), (RED, "own")]
    for a, c, sag in (((-9.0, 3.5, 7.0), (0.0, 3.5, 0.0), 0.7), ((0.0, 3.5, 0.0), (9.0, 3.5, 7.0), 0.7),
                      ((-9.0, 3.5, 7.0), (9.0, 3.5, 7.0), 0.9)):
        a, c = np.array(a), np.array(c)
        at = lambda t: a + (c - a) * t - np.array((0.0, sag * 4 * t * (1 - t), 0.0))
        kit.use("rope", (0.9, 0.9, 0.85))
        kit.tube([at(t) for t in np.linspace(0, 1, 13)], 0.008, 3, caps=False)
        count = round(float(np.linalg.norm(c - a)) / 0.42)
        for i in range(count):
            u, v = at((i + 0.15) / count), at((i + 0.85) / count)
            low = (u + v) / 2 - np.array((0.0, 0.34, 0.0)) + np.array((0.0, 0.0, float(rng.uniform(-0.06, 0.06))))
            kit.use("canvas", *paints[i % len(paints)], size=0.5)
            _leaf(kit, [tuple(u), tuple(low), tuple(v)])


def chess(kit, cell=0.5):
    """A board on the ground with figures as high as the children."""
    for i in range(8):
        for k in range(8):
            kit.use("plain", (0.78, 0.77, 0.72) if (i + k) % 2 else (0.32, 0.35, 0.36))
            x, z = (i - 4) * cell, (k - 4) * cell
            kit.box((x, -0.02, z), (x + cell, 0.012, z + cell), 0.0)
    pawn = [(0.14, 0.0), (0.14, 0.05), (0.06, 0.14), (0.05, 0.34), (0.1, 0.37), (0.05, 0.4), (0.09, 0.47), (0.07, 0.55),
            (0.0, 0.58)]
    tall = [(0.17, 0.0), (0.17, 0.06), (0.08, 0.18), (0.06, 0.6), (0.13, 0.64), (0.08, 0.68), (0.13, 0.84), (0.1, 0.86),
            (0.0, 0.94)]
    tower = [(0.16, 0.0), (0.16, 0.06), (0.1, 0.14), (0.09, 0.42), (0.14, 0.46), (0.14, 0.6), (0.1, 0.6), (0.1, 0.55),
             (0.0, 0.55)]
    men = [(0, 0, tower), (4, 0, tall), (3, 1, tall), (7, 0, tower), (0, 1, pawn), (1, 2, pawn), (4, 3, pawn),
           (6, 1, pawn),
           (7, 2, pawn)]
    for side in (0, 1):
        kit.use("plain", (0.8, 0.79, 0.73) if side else (0.24, 0.26, 0.28))
        for i, k, form in men:
            if side:
                i, k = 7 - i, 7 - k
                if (i, k) == (3, 4):
                    k = 5
            with kit.at((i - 3.5) * cell, 0.012, (k - 3.5) * cell):
                kit.turned(form, 9)
