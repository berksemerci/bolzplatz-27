# SPDX-License-Identifier: GPL-2.0-or-later
"""What the people of the house have made of their roof: a floor of boards
with deck chairs and a radio, tomatoes and herbs, strings of bulbs, a loft
for pigeons, washing. Imported by rooftop_gathered.py."""
import math

import numpy as np

import junk
import market_square as square
import rooftop_plan as p
import rooftop_things as things
import yard

BOARD, SILVER, WARM = (0.72, 0.6, 0.47), (0.66, 0.62, 0.55), (0.78, 0.6, 0.42)
CREAM = (0.94, 0.91, 0.83)


def platform(kit, x0, x1, z0, z1, high=0.13):
    """A floor of boards on joists."""
    with kit.light(14.0):
        kit.use("deck", BOARD)
        kit.add([(x0, high, z1), (x1, high, z1), (x1, high, z0), (x0, high, z0)], [[0, 1, 2, 3]],
                [(0, 0), (x1 - x0, 0), (x1 - x0, z1 - z0), (0, z1 - z0)],
                [(0, 0), (x1 - x0, 0), (x1 - x0, z1 - z0), (0, z1 - z0)], [0], [(x1 - x0, z1 - z0)])
    kit.density = 0.0
    kit.use("timber", tuple(k * 0.85 for k in BOARD))
    for low, top in (((x0 - 0.03, 0.0, z1), (x1 + 0.03, high + 0.01, z1 + 0.03)),
                     ((x0 - 0.03, 0.0, z0 - 0.03), (x1 + 0.03, high + 0.01, z0)),
                     ((x0 - 0.03, 0.0, z0), (x0, high + 0.01, z1)), ((x1, 0.0, z0), (x1 + 0.03, high + 0.01, z1))):
        kit.box(low, top, 0.0)


def trough(kit, wide, high=0.46, deep=0.42, tone=WARM):
    """A box of planks full of earth. Returns the height of the earth."""
    kit.density = 0.0
    half, d = wide / 2, deep / 2
    rows = 3
    for i in range(rows):
        kit.use("timber", tone).shade(0.1)
        y0, y1 = high * i / rows, high * (i + 1) / rows - 0.008
        kit.box((-half, y0, d - 0.02), (half, y1, d), 0.0, 0)
        kit.box((-half, y0, -d), (half, y1, -d + 0.02), 0.0, 0)
        for s in (-1, 1):
            a, c = sorted((s * half, s * (half - 0.02)))
            kit.box((a, y0, -d + 0.02), (c, y1, d - 0.02), 0.0, 2)
    kit.use("timber", tuple(k * 0.86 for k in tone))
    for s in (-1, 1):
        a, c = sorted((s * (half + 0.01), s * (half - 0.05)))
        kit.box((a, 0.0, d), (c, high + 0.02, d + 0.025), 0.0, 1)
    kit.use("bark", (0.46, 0.36, 0.28))
    kit.add([(-half, high - 0.05, d - 0.02), (half, high - 0.05, d - 0.02), (half, high - 0.05, -d + 0.02),
             (-half, high - 0.05, -d + 0.02)],
            [[0, 1, 2, 3]], [(0, 0), (wide, 0), (wide, deep), (0, deep)])
    return high - 0.05


def _tuft(kit, x, y, z, r, tone, tall=1.0):
    kit.use("moss", tone).shade(0.2)
    with kit.at(x, y, z, turn=kit.between(0, 90), tilt=kit.between(-22, 22)):
        kit.turned([(r * 0.5, -r * 0.5 * tall), (r, 0.0), (0.0, r * 0.9 * tall)], 6)


def tomatoes(kit, wide=2.2, plants=5):
    """Tomatoes on canes, as tall as a child."""
    y = trough(kit, wide)
    for i in range(plants):
        x = ((i + 0.5) / plants - 0.5) * (wide - 0.2)
        high = kit.between(1.15, 1.45)
        kit.use("timber", (0.8, 0.7, 0.5))
        kit.tube([(x, y, 0.0), (x + kit.between(-0.04, 0.04), y + high, 0.0)], 0.009, 4)
        for k in range(9):
            t = (k + 0.4) / 9
            a = k * 2.4 + i
            _tuft(kit, x + math.sin(a) * 0.13 * (1.15 - t), y + high * t, math.cos(a) * 0.13 * (1.15 - t),
                  0.14 * (1.2 - 0.5 * t), (0.52, 0.7, 0.4))
        for k in range(7):
            a = k * 2.1 + i * 1.3
            tone = [(0.84, 0.2, 0.13), (0.88, 0.32, 0.14), (0.86, 0.6, 0.2), (0.6, 0.66, 0.26)][(k + i) % 4]
            kit.use("plain", tone)
            with kit.at(x + math.sin(a) * 0.17, y + 0.22 + k * 0.13, 0.05 + abs(math.cos(a)) * 0.13):
                kit.turned([(0.02, -0.036), (0.043, 0.0), (0.0, 0.036)], 7)


def herbs(kit, wide=1.9):
    """Herbs in all kinds of green, one of them in flower."""
    y = trough(kit, wide, 0.38, 0.4)
    kinds = [((0.5, 0.7, 0.36), 1.0, None), ((0.68, 0.76, 0.66), 1.5, (0.58, 0.48, 0.76)),
             ((0.4, 0.6, 0.34), 0.9, None),
             ((0.72, 0.82, 0.42), 1.2, None), ((0.5, 0.62, 0.5), 1.6, (0.93, 0.9, 0.84))]
    for i in range(round(wide * 11)):
        x = (i + 0.5) / round(wide * 11) * (wide - 0.14) - wide / 2 + 0.07
        tone, tall, flower = kinds[int((x + wide / 2) / wide * 4.999)]
        for z in (-0.09, 0.09):
            _tuft(kit, x, y + 0.07 * tall, z + kit.between(-0.03, 0.03), kit.between(0.07, 0.1), tone, tall)
        if flower is not None:
            kit.use("plain", flower).shade(0.1)
            with kit.at(x, y + 0.2 * tall, kit.between(-0.1, 0.1)):
                kit.turned([(0.018, -0.07), (0.022, 0.0), (0.0, 0.07)], 5)


def deck_chair(kit, by="accent", paint=(1.0, 1.0, 1.0), back=(0.95, 0.92, 0.84)):
    """A folding chair of ash with a striped cloth. One looks along z."""
    kit.density = 0.0
    kit.use("timber", (0.82, 0.68, 0.48))
    for s in (-1, 1):
        x = s * 0.3
        kit.beam((x, 0.02, 0.56), (x, 0.98, -0.52), 0.03, 0.05, 0.0)
        kit.beam((x * 0.88, 0.02, -0.5), (x * 0.88, 0.5, 0.42), 0.03, 0.05, 0.0)
    for y, z, w in ((0.97, -0.5, 0.33), (0.49, 0.41, 0.3), (0.03, -0.48, 0.3), (0.05, 0.54, 0.3)):
        kit.tube([(-w, y, z), (w, y, z)], 0.016, 5)
    line = [(0.49, 0.42), (0.36, 0.24), (0.28, 0.04), (0.33, -0.16), (0.56, -0.33), (0.97, -0.51)]
    stripes = 5
    for i in range(stripes):
        x0, x1 = -0.26 + 0.52 * i / stripes, -0.26 + 0.52 * (i + 1) / stripes
        kit.use("canvas", paint if i % 2 == 0 else back, by if i % 2 == 0 else "own")
        rows = [[(x0, y, z), (x1, y, z)] for y, z in line]
        kit.surface(rows)
        kit.surface([[(x, y - 0.008, z - 0.004) for x, y, z in row] for row in rows], flip=True)


def low_table(kit):
    """A cable drum of wood for a table, a radio on it, glasses, a melon."""
    with kit.at(scale=0.78):
        junk.spool(kit)


def radio(kit):
    """A portable radio with two round speakers and a long aerial."""
    kit.density = 0.0
    kit.use("plain", (0.78, 0.3, 0.22))
    kit.box((-0.24, 0.0, -0.06), (0.24, 0.24, 0.06), 0.014, 0)
    kit.use("plain", (0.9, 0.88, 0.82))
    kit.box((-0.22, 0.17, 0.06), (0.22, 0.225, 0.066), 0.0, 0)
    for s in (-1, 1):
        with kit.at(s * 0.14, 0.09, 0.062, tilt=90):
            kit.use("plain", (0.14, 0.14, 0.15))
            kit.disc(0.068, 0.0, 12)
            kit.use("steel", (0.8, 0.8, 0.78))
            kit.turned([(0.076, 0.0), (0.072, 0.008), (0.062, 0.006)], 12)
            kit.turned([(0.02, 0.004), (0.0, 0.012)], 8)
    kit.use("steel", (0.8, 0.81, 0.8))
    kit.tube([(0.2, 0.24, -0.03), (0.42, 0.72, -0.05)], 0.005, 3)
    kit.tube([(-0.2, 0.24, 0.0), (-0.19, 0.3, 0.0), (0.19, 0.3, 0.0), (0.2, 0.24, 0.0)], 0.009, 4)


def telescope(kit, turn=0.0, up=14.0):
    """On three legs, for the moon and for the other side of the river. It
    looks along negative z."""
    kit.density = 0.0
    kit.use("timber", (0.6, 0.42, 0.28))
    for i in range(3):
        a = i * 2 * math.pi / 3 + 0.4
        kit.beam((math.sin(a) * 0.42, 0.0, math.cos(a) * 0.42), (math.sin(a) * 0.05, 1.16, math.cos(a) * 0.05), 0.035,
                 0.045, 0.0)
    kit.use("steel", (0.3, 0.31, 0.33))
    kit.turned([(0.07, 1.13), (0.08, 1.2), (0.04, 1.28), (0.0, 1.3)], 8)
    with kit.at(0.0, 1.38, 0.0, turn=turn):
        c, s = math.cos(math.radians(up)), math.sin(math.radians(up))

        def along(t, r):
            return (0.0, t * s, -t * c), r
        for stops, tone in ((((-0.62, 0.028), (-0.5, 0.028)), (0.2, 0.2, 0.22)),
                            (((-0.5, 0.045), (-0.28, 0.048)), (0.8, 0.66, 0.34)),
                            (((-0.28, 0.062), (0.55, 0.066)), (0.93, 0.92, 0.88)),
                            (((0.55, 0.078), (0.78, 0.082)), (0.24, 0.25, 0.28))):
            kit.use("plain", tone)
            path, radii = zip(*[along(t, r) for t, r in stops])
            kit.tube(path, radii, 12)


def loft(kit):
    """A small house on legs for pigeons: a landing board, arches to go in
    by, a front of wire. It looks along z."""
    kit.density = 0.0
    half, deep, foot, eave = 1.35, 1.25, 0.55, 2.05
    for x in (-half + 0.08, half - 0.08):
        for z in (-0.06, -deep + 0.06):
            kit.use("timber", SILVER)
            kit.box((x - 0.045, 0.0, z - 0.045), (x + 0.045, foot, z + 0.045), 0.0, 1)
    with kit.light(14.0):
        # Upright boards in the paint of the ground and in white by turns.
        kit.use("timber", (0.6, 0.5, 0.4))
        kit.box((-half, foot, -deep), (half, foot + 0.06, 0.0), 0.0, 0)
    count = 15
    wide = 2 * half / count
    for i in range(count):
        x0, x1 = -half + i * wide, -half + (i + 1) * wide - 0.008
        by = "accent" if i % 2 == 0 else "own"
        kit.use("timber", (1.0, 1.0, 1.0) if by == "accent" else CREAM, by).shade(0.06)
        open_ = 4 <= i <= 10
        kit.box((x0, foot + 0.06, -0.025), (x1, foot + 0.5 if open_ else eave, 0.0), 0.0, 1)
        if open_:
            kit.box((x0, eave - 0.22, -0.025), (x1, eave, 0.0), 0.0, 1)
    for s in (-1, 1):
        for i in range(7):
            z0, z1 = -deep + i * deep / 7, -deep + (i + 1) * deep / 7 - 0.008
            kit.use("timber", CREAM).shade(0.07)
            a, c = sorted((s * half, s * (half - 0.025)))
            kit.box((a, foot + 0.06, z0), (c, eave + 0.3 * (1.0 - (z1 + deep) / deep * 0.0) - 0.16 * (z1
                                                                                                      + deep) / deep,
                                           z1), 0.0, 1)
    kit.use("timber", (0.66, 0.56, 0.44))
    kit.box((-half, foot + 0.06, -deep), (half, eave + 0.25, -deep + 0.03), 0.0, 1)
    # Wire over the opening, perches behind it, dark inside.
    a, c = -half + 4 * wide, -half + 11 * wide
    kit.use("plain", (0.13, 0.11, 0.1))
    kit.add([(a, foot + 0.5, -0.5), (c, foot + 0.5, -0.5), (c, eave - 0.2, -0.5), (a, eave - 0.2, -0.5)],
            [[0, 1, 2, 3]],
            [(0, 0), (1, 0), (1, 1), (0, 1)])
    kit.use("timber", CREAM)
    for x in (a, (a + c) / 2, c):
        kit.box((x - 0.025, foot + 0.48, -0.03), (x + 0.025, eave - 0.2, 0.012), 0.0, 1)
    kit.use("steel", (0.62, 0.63, 0.6))
    for x in np.linspace(a, c, 19)[1:-1]:
        kit.tube([(x, foot + 0.5, -0.01), (x, eave - 0.2, -0.01)], 0.004, 3, caps=False)
    for y in np.linspace(foot + 0.5, eave - 0.2, 8)[1:-1]:
        kit.tube([(a, y, -0.01), (c, y, -0.01)], 0.004, 3, caps=False)
    kit.use("timber", (0.7, 0.56, 0.4))
    kit.tube([(a, foot + 0.72, -0.28), (c, foot + 0.72, -0.28)], 0.018, 5)
    kit.box((a - 0.1, foot + 0.4, 0.0), (c + 0.1, foot + 0.43, 0.3), 0.0, 0)
    # Arches beside the wire.
    for x in (-half + 1.1 * wide, -half + 2.9 * wide, half - 1.1 * wide, half - 2.9 * wide):
        ring = [(x - 0.085, foot + 0.95), (x + 0.085, foot + 0.95),
                *[(x + 0.085 * math.cos(t), foot + 1.1 + 0.085 * math.sin(t))
                                                                      for t in np.linspace(0, math.pi, 7)]]
        kit.use("plain", (0.1, 0.09, 0.09))
        kit.add([(*q, 0.006) for q in ring], [list(range(len(ring)))], ring)
        kit.use("timber", (0.7, 0.56, 0.4))
        kit.box((x - 0.11, foot + 0.91, 0.0), (x + 0.11, foot + 0.935, 0.13), 0.0, 0)
    # A roof that leans back, covered with felt.
    with kit.light(12.0):
        kit.use("plaster", (0.36, 0.42, 0.4))
        x, z0, z1, y0, y1 = half + 0.16, 0.3, -deep - 0.14, eave + 0.02, eave + 0.36
        kit.solid([(-x, y0, z1), (x, y0, z1), (x, y1 - 0.25, z0), (-x, y1 - 0.25, z0), (-x, y1, z1), (x, y1, z1),
                   (x, y1 - 0.18, z0),
                   (-x, y1 - 0.18, z0)], things.BLOCK, 0.0)
    for x, z, turn, size in ((-0.9, 0.12, 30, 1.1), (-0.55, 0.1, 200, 1.05), (0.35, 0.05, 80, 1.1),
                             (1.1, 0.16, -60, 1.1)):
        with kit.at(x, eave + 0.2, z):
            square.pigeon(kit, turn, False, size)
    for x, turn in ((-0.3, 100), (0.5, 60)):
        with kit.at(x, foot + 0.43, 0.17):
            square.pigeon(kit, turn, x > 0, 1.05)


def stool(kit, by="own", paint=(0.45, 0.55, 0.5)):
    kit.density = 0.0
    kit.use("timber", paint, by)
    kit.turned([(0.0, 0.42), (0.17, 0.42), (0.17, 0.46), (0.0, 0.46)], 12)
    for i in range(3):
        a = i * 2 * math.pi / 3
        kit.tube([(math.sin(a) * 0.17, 0.0, math.cos(a) * 0.17), (math.sin(a) * 0.1, 0.43, math.cos(a) * 0.1)], 0.015,
                 4)


def can(kit, paint=(0.42, 0.6, 0.5)):
    """A watering can."""
    kit.density = 0.0
    kit.use("steel", paint)
    kit.turned([(0.0, 0.0), (0.11, 0.0), (0.105, 0.24), (0.09, 0.25), (0.0, 0.22)], 12)
    kit.tube([(0.09, 0.05, 0.0), (0.2, 0.16, 0.0), (0.32, 0.31, 0.0)], [0.022, 0.018, 0.015], 6)
    with kit.at(0.33, 0.325, 0.0, roll=-45):
        kit.turned([(0.015, 0.0), (0.045, 0.045), (0.0, 0.055)], 9)
    kit.tube([(-0.1, 0.08, 0.0), (-0.2, 0.2, 0.0), (-0.1, 0.34, 0.0), (0.06, 0.25, 0.0)], 0.009, 4)


def pool(kit, r=0.95):
    """A paddling pool somebody has filled for the children."""
    kit.density = 0.0
    for i, (y, tone, by) in enumerate(((0.09, (0.9, 0.9, 0.88), "own"), (0.25, (1, 1, 1), "accent"))):
        kit.use("rubber", (1, 1, 1))
        kit.use("plain", tone, by)
        kit.turned([(r + 0.085 * math.sin(t), y - 0.085 * math.cos(t)) for t in np.linspace(0.0, 1.25 * math.pi, 7)],
                   22)
    kit.use("plain", (0.5, 0.74, 0.8))
    kit.turned([(r - 0.07, 0.3), (r - 0.085, 0.2)], 22)
    kit.use("plain", (0.42, 0.68, 0.74))
    kit.turned([(r - 0.05, 0.22), (0.0, 0.22)], 22)
    kit.use("plain", (0.95, 0.75, 0.22))
    with kit.at(0.25, 0.25, 0.2, turn=40):
        junk.ball_shape(kit, (0.0, 0.02, 0.0), (0.09, 0.055, 0.06), 8, 5)
        junk.ball_shape(kit, (0.06, 0.1, 0.0), (0.042, 0.042, 0.042), 8, 5)
        kit.use("plain", (0.9, 0.45, 0.15))
        kit.tube([(0.095, 0.095, 0.0), (0.13, 0.09, 0.0)], [0.02, 0.006], 4)


def corner(kit):
    """The floor of boards behind the far fence and all that is on it."""
    x0, x1 = p.DECK_X
    z0, z1 = p.DECK_Z
    platform(kit, x0, x1, z0, z1)
    y = 0.13
    with kit.at(0.0, y, 0.0):
        # Green along the rail.
        for x, make, wide in ((-19.2, tomatoes, 2.1), (-16.8, herbs, 1.9), (-14.6, tomatoes, 2.0)):
            with kit.at(x, 0.0, z0 + 0.3):
                make(kit, wide)
        for x, z, turn in ((-12.9, -17.6, 24), (-11.5, -17.5, -14)):
            with kit.at(x, 0.0, z, turn=turn):
                deck_chair(kit)
        with kit.at(-12.2, 0.0, -16.75, turn=10):
            low_table(kit)
        with kit.at(-12.25, 0.38, -16.8, turn=12):
            radio(kit)
        with kit.at(-9.3, 0.0, -19.4):
            telescope(kit, turn=-24)
        with kit.at(-18.4, 0.0, -17.2, turn=70):
            junk.sofa(kit)
        with kit.at(-16.7, 0.0, -17.5, turn=4, scale=0.9):
            junk.crates(kit)
        for x, z in ((-15.5, -16.9), (-10.0, -18.4)):
            with kit.at(x, 0.0, z):
                stool(kit)
        with kit.at(-15.6, 0.0, -19.4, turn=200):
            can(kit)
        for x, z, high in ((-20.0, -18.6, 0.34), (-20.05, -18.05, 0.26), (-13.2, -19.9, 0.36), (-12.7, -20.0, 0.28),
                           (-8.7, -16.4, 0.38),
                           (-8.75, -16.95, 0.28), (-8.7, -20.0, 0.34)):
            with kit.at(x, 0.0, z):
                potted(kit, high)
        with kit.at(-11.2, 0.0, z0 + 0.3):
            herbs(kit, 1.5)
        with kit.at(-10.6, 0.11, -16.5):
            junk.football(kit)
        with kit.at(-17.5, 0.0, -16.3, turn=35):
            junk.cat(kit)
    # Strings of bulbs from post to post.
    posts = [(x, z) for z in (z0 + 0.1, z1 - 0.06) for x in (x0 + 0.1, (x0 + x1) / 2, x1 - 0.1)]
    for x, z in posts:
        kit.use("timber", (0.62, 0.52, 0.42))
        kit.box((x - 0.045, 0.0, z - 0.045), (x + 0.045, 2.75, z + 0.045), 0.0, 1)
    top = 2.68
    for i, j, bulbs in ((0, 1, 9), (1, 2, 9), (3, 4, 9), (4, 5, 9), (0, 4, 9), (4, 2, 9)):
        q, r = posts[i], posts[j]
        things.string(kit, (q[0], top, q[1]), (r[0], top, r[1]), 0.42, bulbs)


def _cloth(kit, x, top, wide, long, paint, folds=1):
    """A piece of washing on the line. Its two sides lie a little apart, or
    each would take the light from the other."""
    kit.use("canvas", paint)
    turn = kit.between(0.0, 6.28)
    for side in (1, -1):
        rows = []
        for t in (1.0, 0.66, 0.33, 0.0):
            rows.append([(x + u * wide, top - t * long - 0.03 * math.sin((u + 0.5) * math.pi) * (1 - t),
                          0.012 * side + 0.04 * t * math.sin(u * folds * 6.28 + turn))
                         for u in np.linspace(-0.5, 0.5, 9)])
        kit.surface(rows, flip=side < 0)
    kit.use("timber", (0.8, 0.68, 0.5))
    for s in (-0.42, 0.42):
        kit.box((x + s * wide - 0.008, top - 0.045, -0.018), (x + s * wide + 0.008, top + 0.03, 0.018), 0.0)


def line(kit):
    """The washing of two families, hardly moving in the evening air."""
    kit.density = 0.0
    with kit.at(-28.6, 0.0, 4.5, turn=90):
        kit.use("steel", (0.62, 0.65, 0.62))
        for x in (-3.4, 3.4):
            kit.tube([(x, -0.05, 0.0), (x, 2.15, 0.0)], 0.032, 6)
            kit.tube([(x, 2.07, -0.3), (x, 2.07, 0.3)], 0.018, 5)

        def height(x):
            return 2.05 - 0.19 * (1.0 - (x / 3.4) ** 2)

        kit.rope([(x, height(x), 0.0) for x in np.linspace(-3.4, 3.4, 9)], 0.01)
        for x, wide, long, paint in ((-2.2, 1.6, 1.2, (0.92, 0.9, 0.84)), (-0.75, 0.62, 0.95, (0.6, 0.7, 0.76)),
                                     (2.25, 1.6, 1.2, (0.72, 0.78, 0.86))):
            _cloth(kit, x, height(x), wide, long, paint)
        for x, paint, size in ((0.05, (0.9, 0.84, 0.7), 1.0), (0.95, (0.78, 0.5, 0.44), 0.7)):
            top = height(x)
            _cloth(kit, x, top, 0.54 * size, 0.72 * size, paint, 2)
            for s in (-1, 1):
                # A sleeve, hanging down.
                kit.use("canvas", tuple(0.94 * k for k in paint))
                flat = [(x + s * 0.27 * size, top - 0.5 * size), (x + s * 0.27 * size, top - 0.72 * size),
                        (x + s * 0.43 * size, top - 1.02 * size), (x + s * 0.53 * size, top - 0.93 * size)]
                for way in (1, -1):
                    ring = flat if s * way < 0 else flat[::-1]
                    kit.add([(u, v, 0.012 * way) for u, v in ring[::-1]], [[0, 1, 2, 3]], ring[::-1])


def potted(kit, high=0.3):
    """A clay pot with something green in it."""
    yard.pot(kit, high)
    for i in range(9):
        a = i * 2.4 + high * 9.0
        long = high * kit.between(0.9, 1.5)
        x, z = math.sin(a), math.cos(a)
        kit.use("moss", (0.55, 0.74, 0.42)).shade(0.2)
        foot, mid = (x * 0.03, high * 0.85, z * 0.03), (x * long * 0.3, high * 0.9 + long * 0.55, z * long * 0.3)
        tip, w = (x * long * 0.72, high * 0.85 + long * 0.62, z * long * 0.72), long * 0.13
        left, right = (mid[0] + z * w, mid[1], mid[2] - x * w), (mid[0] - z * w, mid[1], mid[2] + x * w)
        for ring in ([foot, right, tip, left], [left, tip, right, foot]):
            kit.add(ring, [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
