# SPDX-License-Identifier: GPL-2.0-or-later
"""The small things of a park: lamps, a sundial, an arch for roses, the cart
of the ice-cream man, a chess table, a picnic, a kite, animals, railings.
Imported by parkland.py. Each stands on the origin and faces positive z."""
import math

import numpy as np

import planting
from pavilion import BOTTLE, OAK

IRON = (0.2, 0.28, 0.26)
GOLD = (0.86, 0.66, 0.3)
STONE = (0.9, 0.87, 0.8)
GLOW = (1.0, 0.95, 0.85)
LAMP = 3.3


def _round(kit, r, high=1.0, sides=8, rings=6, y=0.0):
    """A ball, or an egg."""
    kit.turned([(r * math.cos(a), y + r * high * math.sin(a)) for a in np.linspace(-math.pi / 2, math.pi / 2, rings)],
               sides)


# --- lamps and benches ------------------------------------------------------------------------

def lamp(kit, arms=1):
    """A slim post of cast iron with a globe of milky glass, or three."""
    kit.density = 0.0
    kit.use("plain", BOTTLE)
    kit.turned([(0.17, -0.05), (0.17, 0.07), (0.12, 0.13), (0.11, 0.42), (0.075, 0.55), (0.095, 0.61), (0.055, 0.7),
                (0.045, 2.5), (0.07, 2.55), (0.045, 2.6), (0.04, LAMP - 0.3)], 8)
    places = [(0.0, LAMP, 0.0)]
    if arms > 1:
        places = [(math.sin(a) * 0.48, LAMP - 0.3, math.cos(a) * 0.48) for a in (0.5, 2.6, 4.7)] + [(0.0, LAMP + 0.16,
                                                                                                     0.0)]
        kit.tube([(0, LAMP - 0.3, 0), (0, LAMP - 0.02, 0)], 0.03, 5)
        for x, y, z in places[:-1]:
            kit.tube([(0, 2.5, 0), (x * 0.6, 2.46, z * 0.6), (x, 2.62, z), (x, y - 0.17, z)], 0.02, 5, caps=False)
    for x, y, z in places:
        with kit.at(x, y, z):
            kit.use("plain", BOTTLE)
            kit.turned([(0.03, -0.31), (0.1, -0.2), (0.11, -0.14)], 8)
            kit.use("plain", GLOW, by="lamp")
            kit.turned([(0.1, -0.15), (0.19, -0.06), (0.2, 0.04), (0.15, 0.14), (0.07, 0.19)], 10)
            kit.use("plain", BOTTLE)
            kit.turned([(0.12, 0.165), (0.05, 0.22), (0.02, 0.25), (0.035, 0.29), (0.0, 0.34)], 8)


def round_bench(kit, r=0.95):
    """A bench all around an old tree, in six parts."""
    kit.density = 0.0
    for k in range(6):
        with kit.at(turn=60 * k):
            for i in range(4):
                near = r + 0.06 + i * 0.115
                half = near * math.tan(math.pi / 6) - 0.006
                kit.use("timber", (0.86, 0.72, 0.54)).shade(0.1)
                far = half + 0.1 * math.tan(math.pi / 6)
                _slat(kit, half, far, near, 0.43)
            for y in (0.6, 0.76):
                half = (r - 0.02) * math.tan(math.pi / 6)
                kit.use("timber", (0.86, 0.72, 0.54)).shade(0.1)
                kit.box((-half, y, r - 0.06), (half, y + 0.11, r - 0.03), 0.0, 0)
        with kit.at(turn=60 * k + 30):
            kit.use("plain", IRON)
            out = r / math.cos(math.pi / 6)
            kit.tube([(0, 0.0, out + 0.5), (0, 0.4, out + 0.44), (0, 0.4, out - 0.04), (0, 0.88, out - 0.1)], 0.022, 4)
            kit.tube([(0, 0.0, out - 0.04), (0, 0.4, out + 0.05)], 0.022, 4)


def _slat(kit, half, far, z, y):
    points = [(-half, y, z), (half, y, z), (far, y, z + 0.1), (-far, y, z + 0.1)]
    points += [(px, py + 0.035, pz) for px, py, pz in points]
    kit.faceted(points, [[4, 7, 6, 5], [0, 1, 2, 3], [3, 2, 6, 7]], 0)


# --- the round garden --------------------------------------------------------------------------

def sundial(walls, kit):
    """Two steps, a pillar like a vase, and a plate with a pointer."""
    walls.density = 0.0
    for r, y0, y1 in ((0.95, -0.05, 0.14), (0.66, 0.14, 0.28)):
        walls.use("granite", (1.0, 0.97, 0.9))
        walls.turned([(r, y0), (r, y1 - 0.02), (r - 0.02, y1), (0.0, y1)], 16)
    kit.density = 0.0
    kit.use("concrete", STONE)
    kit.turned([(0.34, 0.28), (0.34, 0.36), (0.25, 0.42), (0.17, 0.5), (0.24, 0.72), (0.22, 0.86), (0.13, 1.02),
                (0.16, 1.1),
                (0.3, 1.18), (0.33, 1.26), (0.0, 1.27)], 14)
    with kit.at(0.0, 1.27, 0.0):
        kit.use("steel", GOLD)
        kit.turned([(0.29, 0.0), (0.29, 0.02), (0.26, 0.03), (0.0, 0.03)], 20)
        kit.use("plain", (0.3, 0.27, 0.2))
        for k in range(12):
            a = k * math.pi / 6
            kit.beam((math.sin(a) * 0.2, 0.033, math.cos(a) * 0.2), (math.sin(a) * 0.25, 0.033, math.cos(a) * 0.25),
                     0.014,
                     0.006, 0.0)
        kit.use("steel", GOLD)
        for s in (-1, 1):
            ring = [(0.0, 0.03, 0.17), (0.0, 0.03, -0.15), (0.0, 0.3, -0.17)]
            kit.add([(s * 0.008, y, z) for _, y, z in ring], [[0, 1, 2] if s > 0 else [2, 1, 0]], [(0, 0)] * 3)


def rose_arch(kit, tones=(planting.ROSE, planting.ROSE, planting.WHITE, planting.RED)):
    """Hoops of iron over a path, and roses that have climbed them."""
    kit.density = 0.0
    bow = lambda r, x=0.0: [(-r, 0.0), (-r, 1.55)] + [(math.cos(a) * -r, 1.55 + math.sin(a) * r * 0.95)
                                                      for a in np.linspace(0.35, math.pi - 0.35, 8)] + [(r, 1.55),
                                                                                                        (r, 0.0)]
    for z in (-0.55, 0.0, 0.55):
        kit.use("plain", IRON)
        kit.tube([(x, y, z) for x, y in bow(1.12)], 0.02, 5)
    for x, y in bow(1.12)[1:-1]:
        kit.tube([(x, y, -0.55), (x, y, 0.55)], 0.01, 3, caps=False)
    for s in (-1, 1):
        for y in (0.4, 0.8, 1.2):
            kit.tube([(s * 1.12, y, -0.55), (s * 1.12, y, 0.55)], 0.01, 3, caps=False)
    left = [(x, y, 0.0) for x, y in bow(1.16)]
    for z, part in ((0.46, left), (-0.4, left[::-1])):
        path = [(x, y, z + 0.08 * math.sin(i * 1.3)) for i, (x, y, _) in enumerate(part)][:10]
        planting.climbing(kit, path, tones, dense=24, wide=0.24, size=0.15, blooms=0.4)
    planting.climbing(kit, [(x, y, 0.1 * math.sin(i)) for i, (x, y, _) in enumerate(left[2:-2])], tones, 24, 0.28, 0.15,
                      0.42)


def urn(kit):
    """A vase of stone with a clipped ball or flowers in it."""
    kit.density = 0.0
    kit.use("concrete", STONE)
    kit.box((-0.24, -0.05, -0.24), (0.24, 0.34, 0.24), 0.02, 1)
    kit.turned([(0.17, 0.34), (0.1, 0.42), (0.1, 0.47), (0.26, 0.6), (0.31, 0.78), (0.36, 0.84), (0.33, 0.87),
                (0.0, 0.84)], 12)
    kit.use("plain")
    for i in range(20):
        planting.leaf(kit, (0, 0.84, 0), i * planting.TURN, 0.34, 0.07, 0.35 + 0.5 * (i / 20), 0.9)
    for i in range(16):
        a, r = i * planting.TURN, 0.28 * math.sqrt((i + 0.5) / 16)
        planting.disc(kit, (math.sin(a) * r, 1.04 - r * 0.35, math.cos(a) * r), 0.055,
                      planting.RED if i % 3 else planting.WHITE)


# --- the ice-cream man, the players of chess -----------------------------------------------------

def ice_cart(kit):
    """A cart on two large wheels under a parasol; cones of ice in front."""
    import ashore
    import cargo
    kit.density = 0.0
    kit.use("steel", (0.96, 0.93, 0.85))
    kit.box((-0.72, 0.5, -0.36), (0.72, 1.06, 0.36), 0.04, 0)
    kit.use("steel", (1, 1, 1), "accent")
    kit.box((-0.73, 0.6, -0.37), (0.73, 0.68, 0.37), 0.0, 0)
    kit.box((-0.73, 0.94, -0.37), (0.73, 0.99, 0.37), 0.0, 0)
    kit.use("steel", (0.86, 0.87, 0.86))
    kit.box((-0.76, 1.06, -0.4), (0.76, 1.1, 0.4), 0.012, 0)
    for x in (-0.46, 0.0, 0.46):
        with kit.at(x, 1.1, -0.03):
            kit.turned([(0.17, 0.0), (0.17, 0.03), (0.1, 0.09), (0.03, 0.11), (0.05, 0.14), (0.0, 0.17)], 10)
    # A picture of a cone on its front.
    for x, tones in ((-0.3, ((0.95, 0.72, 0.76), (0.98, 0.95, 0.86))), (0.3, ((0.62, 0.42, 0.3), (0.98, 0.95, 0.86)))):
        kit.use("plain", (0.88, 0.66, 0.38))
        kit.add([(x - 0.06, 0.8, 0.366), (x, 0.69, 0.366), (x + 0.06, 0.8, 0.366)], [[0, 1, 2]], [(0, 0)] * 3)
        for i, tone in enumerate(tones):
            kit.use("plain", tone)
            with kit.at(x, 0.83 + i * 0.055, 0.366 + i * 0.002, tilt=90):
                kit.disc(0.058 - i * 0.01, 0.0, 10)
    for s in (-1, 1):
        cargo.wheel(kit, (-0.28, 0.42, s * 0.46), 0.42, 12)
    kit.use("plain", IRON)
    kit.tube([(-0.28, 0.42, -0.46), (-0.28, 0.42, 0.46)], 0.02, 5)
    for z in (-0.28, 0.28):
        kit.tube([(0.55, 0.52, z), (0.58, 0.0, z)], 0.022, 5)
        kit.tube([(0.7, 0.86, z), (1.05, 0.95, z)], 0.018, 5)
    kit.use("timber", OAK)
    kit.tube([(1.05, 0.95, -0.3), (1.05, 0.95, 0.3)], 0.024, 6)
    # Cones and a jar of wafers.
    kit.use("plain", (0.86, 0.66, 0.4))
    for i in range(3):
        with kit.at(0.63, 1.12 + i * 0.05, 0.22):
            kit.turned([(0.0, 0.0), (0.045, 0.14)], 7)
    with kit.at(-0.05, 0.36, -0.1):
        ashore.parasol(kit)


def chess_table(kit):
    """A table of stone with a board let in, two stools, a game half played."""
    kit.density = 0.0
    kit.use("concrete", STONE)
    kit.turned([(0.3, -0.05), (0.3, 0.05), (0.1, 0.12), (0.09, 0.62), (0.2, 0.7)], 10)
    kit.box((-0.44, 0.7, -0.44), (0.44, 0.78, 0.44), 0.015, 0)
    for i in range(8):
        for j in range(8):
            if (i + j) % 2:
                kit.use("plain", (0.3, 0.27, 0.24))
                x, z = -0.32 + i * 0.08, -0.32 + j * 0.08
                kit.add([(x, 0.783, z + 0.08), (x + 0.08, 0.783, z + 0.08), (x + 0.08, 0.783, z), (x, 0.783, z)],
                        [[0, 1, 2, 3]], [(0, 0)] * 4)
    for tone, spots in (((0.96, 0.93, 0.84), ((0, 7), (2, 5), (4, 6), (5, 4), (7, 6), (6, 7), (3, 4))),
                        ((0.25, 0.2, 0.18), ((1, 1), (3, 2), (4, 0), (5, 3), (7, 1), (0, 2), (6, 0)))):
        for k, (i, j) in enumerate(spots):
            high = 0.085 if k % 3 else 0.13
            kit.use("plain", tone)
            with kit.at(-0.28 + i * 0.08, 0.783, -0.28 + j * 0.08):
                kit.turned([(0.028, 0.0), (0.012, high * 0.4), (0.02, high * 0.75), (0.0, high)], 6)
    for s in (-1, 1):
        with kit.at(0.0, 0.0, s * 0.86):
            kit.use("concrete", STONE)
            kit.turned([(0.19, -0.05), (0.13, 0.1), (0.13, 0.34), (0.21, 0.42), (0.21, 0.47), (0.0, 0.48)], 10)


# --- what people brought ---------------------------------------------------------------------------

def picnic(kit):
    """A chequered cloth on the grass, a basket, a melon, plates, a ball."""
    import junk
    kit.density = 0.0
    n = 8
    for i in range(n):
        for j in range(n):
            tone = ((0.95, 0.93, 0.87), (0.88, 0.5, 0.45), (0.78, 0.26, 0.24))[i % 2 + j % 2]
            kit.use("canvas", tone)
            x, z = -1.0 + i * 0.25, -0.8 + j * 0.2
            y = lambda a, c: 0.035 + 0.012 * math.sin(a * 5.0 + c * 3.0)
            ring = [(x, z + 0.2), (x + 0.25, z + 0.2), (x + 0.25, z), (x, z)]
            kit.add([(a, y(a, c), c) for a, c in ring], [[0, 1, 2, 3]], [(a, c) for a, c in ring])
    with kit.at(-0.45, 0.04, -0.3, turn=20):
        kit.use("rope", (0.86, 0.66, 0.42))
        kit.metres = 0.5
        kit.surface([[(x * (0.9 + 0.1 * t), 0.24 * t, z * (0.9 + 0.1 * t)) for x, z in
                      ((-0.26, 0.17), (0.0, 0.19), (0.26, 0.17), (0.26, -0.17), (0.0, -0.19),
                       (-0.26, -0.17))] for t in (0, 1)],
                    closed_u=True)
        kit.tube([(0.0, 0.2 + 0.22 * math.sin(a), 0.19 * math.cos(a)) for a in np.linspace(0, math.pi, 9)], 0.016, 5)
        kit.use("canvas", (0.95, 0.93, 0.87))
        kit.box((-0.24, 0.22, -0.16), (0.24, 0.27, 0.02), 0.0, 0)
        kit.use("timber", (0.86, 0.6, 0.34))
        kit.tube([(-0.18, 0.28, 0.09), (0.3, 0.4, 0.1)], 0.035, 6)
    with kit.at(0.25, 0.06, -0.35):
        kit.use("plain", (0.25, 0.45, 0.22))
        _round(kit, 0.14, 1.0, 12, 6, 0.13)
    for x, z in ((0.5, 0.1), (-0.1, 0.42), (-0.6, 0.35)):
        with kit.at(x, 0.05, z):
            kit.use("plain", (0.95, 0.95, 0.93))
            kit.turned([(0.06, 0.0), (0.13, 0.02), (0.12, 0.022), (0.0, 0.008)], 12)
            kit.use("plain", (0.86, 0.28, 0.22) if x > 0 else (0.94, 0.8, 0.4))
            _round(kit, 0.04, 0.8, 6, 4, 0.035)
    with kit.at(0.85, 0.16, -0.75):
        junk.football(kit, 0.12)


def kite(kit):
    """A kite that the wind has taken out of somebody's hands. It hangs with
    its middle on the origin."""
    kit.density = 0.0
    tones = ((0.9, 0.36, 0.28), (0.96, 0.8, 0.36), (0.3, 0.5, 0.62), (0.95, 0.92, 0.84))
    tips = [(0.0, 0.62, 0.0), (0.46, 0.12, 0.03), (0.0, -0.66, 0.0), (-0.46, 0.12, 0.03)]
    for i in range(4):
        kit.use("plain", tones[i])
        ring = [(0.0, 0.12, 0.05), tips[i], tips[(i + 1) % 4]]
        kit.add(ring, [[2, 1, 0]], [(0, 0)] * 3)
        kit.add(ring, [[0, 1, 2]], [(0, 0)] * 3)
    tail = [(0.1 * math.sin(t * 2.2), -0.66 - t * 0.33, 0.06 * math.cos(t * 1.7)) for t in np.linspace(0, 5, 11)]
    kit.rope(tail, 0.006, 3)
    for i, at in enumerate(tail[2::2]):
        kit.use("plain", tones[i % 4])
        for s in (-1, 1):
            ring = [at, (at[0] + s * 0.11, at[1] + 0.05, at[2]), (at[0] + s * 0.11, at[1] - 0.05, at[2])]
            kit.add(ring, [[0, 1, 2]], [(0, 0)] * 3)
            kit.add(ring, [[2, 1, 0]], [(0, 0)] * 3)


# --- the keeper's things -------------------------------------------------------------------------------

def wheelbarrow(kit, load=(0.46, 0.34, 0.22)):
    """A barrow with a tray of steel; it points to positive x."""
    import junk
    kit.density = 0.0
    kit.use("steel", (0.3, 0.5, 0.42))
    low = [(-0.35, 0.34, 0.2), (0.2, 0.34, 0.2), (0.2, 0.34, -0.2), (-0.35, 0.34, -0.2)]
    top = [(-0.5, 0.62, 0.31), (0.42, 0.66, 0.31), (0.42, 0.66, -0.31), (-0.5, 0.62, -0.31)]
    for i in range(4):
        j = (i + 1) % 4
        ring = np.array([low[i], low[j], top[j], top[i]])
        kit.faceted(ring, [[0, 1, 2, 3]])
        # Its inside, a little smaller, or the two would shade each other.
        kit.faceted(ring * (0.96, 1.0, 0.95), [[3, 2, 1, 0]])
    kit.faceted(low, [[3, 2, 1, 0]])
    kit.use("bark", load)
    with kit.at(-0.04, 0.5, 0.0):
        kit.turned([(0.44, 0.0), (0.32, 0.16), (0.14, 0.25), (0.0, 0.27)], 8, squash=(1.0, 0.62))
    kit.use("timber", (0.8, 0.64, 0.45))
    for s in (-1, 1):
        kit.beam((0.62, 0.2, s * 0.06), (-1.05, 0.56, s * 0.28), 0.04, 0.05, 0.0)
        kit.beam((-0.36, 0.42, s * 0.2), (-0.44, 0.0, s * 0.24), 0.035, 0.035, 0.0)
    with kit.at(0.62, 0.19, 0.0):
        kit.use("rubber")
        kit.tube([(math.sin(a) * 0.15, math.cos(a) * 0.15, 0.0) for a in np.linspace(0, 2 * math.pi, 13)[:-1]], 0.04, 6,
                 closed=True)
        kit.use("steel", (0.7, 0.3, 0.24))
        with kit.at(tilt=90):
            kit.turned([(0.11, -0.02), (0.11, 0.02), (0.0, 0.03)], 8)
            kit.turned([(0.0, -0.03), (0.11, -0.02)], 8)


def rake(kit, long=1.65):
    """Leaning against a wall behind it."""
    with kit.at(tilt=-9):
        kit.use("timber", (0.84, 0.7, 0.5))
        kit.tube([(0, 0.0, 0), (0, long, 0)], 0.014, 4)
        kit.use("timber", (0.7, 0.54, 0.38))
        kit.box((-0.22, long - 0.02, -0.02), (0.22, long + 0.02, 0.02), 0.0, 0)
        for i in range(9):
            kit.box((-0.2 + i * 0.05 - 0.005, long - 0.01, 0.0), (-0.2 + i * 0.05 + 0.005, long + 0.01, 0.09), 0.0, 2)


def spade(kit):
    with kit.at(tilt=-10):
        kit.use("timber", (0.8, 0.64, 0.45))
        kit.tube([(0, 0.24, 0), (0, 1.0, 0)], 0.016, 4)
        kit.box((-0.06, 1.0, -0.014), (0.06, 1.03, 0.014), 0.0, 0)
        kit.use("steel", (0.56, 0.58, 0.58))
        kit.prism([(-0.085, 0.28), (-0.085, 0.07), (0.0, 0.0), (0.085, 0.07), (0.085, 0.28)], -0.006, 0.006, 0.0)


def watering_can(kit, paint=(0.46, 0.58, 0.5)):
    """Its spout points to positive x."""
    kit.use("steel", paint)
    kit.turned([(0.0, 0.0), (0.12, 0.0), (0.11, 0.26), (0.05, 0.27)], 10)
    kit.tube([(0.1, 0.07, 0), (0.24, 0.2, 0), (0.33, 0.32, 0)], [0.025, 0.018, 0.014], 5)
    with kit.at(0.34, 0.33, 0.0, roll=-48):
        kit.turned([(0.014, 0.0), (0.05, 0.04), (0.0, 0.05)], 8)
    kit.tube([(0.02, 0.27, 0), (0.0, 0.4, 0), (-0.12, 0.38, 0), (-0.16, 0.24, 0), (-0.11, 0.08, 0)], 0.011, 4)


def leaf_heap(kit, tones=((0.72, 0.5, 0.26), (0.62, 0.38, 0.2), (0.78, 0.62, 0.3))):
    kit.use("bark", (0.8, 0.62, 0.4))
    kit.turned([(0.7, -0.03), (0.5, 0.2), (0.22, 0.36), (0.0, 0.4)], 10)
    kit.use("plain")
    for i in range(90):
        a, r = i * planting.TURN, 0.85 * math.sqrt((i + 0.5) / 90)
        tone = tones[i % 3]
        planting.leaf(kit, (math.sin(a) * r, max(0.38 * (1 - (r / 0.72) ** 1.5), 0.0) + 0.01, math.cos(a) * r), i * 1.7,
                      0.1, 0.07,
                      0.35, 0.5, tuple(t * 0.8 for t in tone), tone)


# --- animals ----------------------------------------------------------------------------------------------

def squirrel(kit):
    """Sitting up with a nut. It looks to positive x."""
    kit.density = 0.0
    fur, pale = (0.72, 0.38, 0.2), (0.95, 0.88, 0.76)
    kit.use("plain", fur)
    with kit.at(0.0, 0.09, 0.0, roll=-12):
        _round(kit, 0.065, 1.35, 8, 6)
    with kit.at(0.05, 0.205, 0.0):
        _round(kit, 0.042, 0.95, 8, 5)
    kit.tube([(0.07, 0.2, 0), (0.105, 0.19, 0)], [0.028, 0.012], 6)
    for s in (-1, 1):
        ear = [(0.03, 0.235, s * 0.02), (0.05, 0.235, s * 0.035), (0.03, 0.285, s * 0.035)]
        for ring in (ear, ear[::-1]):
            kit.add(ring, [[0, 1, 2]], [(0, 0)] * 3)
        kit.tube([(0.045, 0.13, s * 0.035), (0.1, 0.14, s * 0.012)], 0.012, 4)
        kit.tube([(-0.02, 0.025, s * 0.05), (0.07, 0.015, s * 0.05)], 0.02, 5)
    kit.tube([(-0.05, 0.03, 0), (-0.13, 0.08, 0), (-0.14, 0.2, 0), (-0.1, 0.3, 0), (-0.15, 0.35, 0), (-0.19, 0.31, 0)],
             [0.02, 0.05, 0.062, 0.058, 0.04, 0.012], 8)
    kit.use("plain", pale)
    with kit.at(0.035, 0.09, 0.0, roll=-12):
        _round(kit, 0.045, 1.3, 7, 5)
    kit.use("plain", (0.42, 0.27, 0.16))
    with kit.at(0.11, 0.145, 0.0):
        _round(kit, 0.018, 1.1, 6, 4)
    kit.use("plain", (0.08, 0.07, 0.06))
    for s in (-1, 1):
        kit.block((0.082, 0.214, s * 0.028), (0.012, 0.014, 0.012), 0.0)


def pigeon(kit, pecks=False, tone=(0.55, 0.57, 0.62)):
    """It looks to positive x."""
    kit.density = 0.0
    kit.use("plain", tone)
    with kit.at(0.0, 0.14, 0.0, roll=-16 if pecks else 10):
        kit.turned([(0.07 * math.cos(a), 0.065 * math.sin(a)) for a in np.linspace(-1.5, 1.57, 6)], 8,
                   squash=(1.8, 1.0))
        kit.use("plain", tuple(t * 0.62 for t in tone))
        kit.box((-0.21, -0.012, -0.03), (-0.09, 0.008, 0.03), 0.0, 0)
        for s in (-1, 1):
            kit.box((-0.14, 0.0, s * 0.055 - 0.01), (0.03, 0.045, s * 0.055 + 0.01), 0.0, 0)
    head = (0.15, 0.07) if pecks else (0.1, 0.27)
    kit.use("plain", (0.3, 0.44, 0.42))
    kit.tube([(0.07, 0.16, 0), (head[0], head[1], 0)], [0.045, 0.026], 6)
    kit.use("plain", tuple(t * 0.8 for t in tone))
    with kit.at(head[0], head[1], 0.0):
        _round(kit, 0.032, 1.0, 7, 5)
    kit.use("plain", (0.3, 0.28, 0.26))
    kit.tube([(head[0] + 0.02, head[1] - 0.005, 0), (head[0] + 0.06, head[1] - (0.03 if pecks else 0.012), 0)],
             [0.011, 0.003],
             4)
    kit.use("plain", (0.82, 0.42, 0.34))
    for s in (-1, 1):
        kit.tube([(0.0, 0.09, s * 0.025), (0.01, 0.0, s * 0.03)], 0.007, 3)


def bird_feeder(kit):
    """A little house on a post, a robin at the seeds."""
    kit.density = 0.0
    kit.use("timber", (0.7, 0.53, 0.38))
    kit.tube([(0, -0.1, 0), (0, 1.45, 0)], 0.045, 6)
    for s in (-1, 1):
        kit.beam((s * 0.04, 1.15, 0), (s * 0.26, 1.44, 0), 0.03, 0.04, 0.0)
    kit.box((-0.36, 1.44, -0.28), (0.36, 1.48, 0.28), 0.0, 0)
    for s in (-1, 1):
        kit.box((-0.36, 1.48, s * 0.27 - 0.01), (0.36, 1.52, s * 0.27 + 0.01), 0.0, 0)
        for z in (-0.2, 0.2):
            kit.box((s * 0.27 - 0.015, 1.48, z - 0.015), (s * 0.27 + 0.015, 1.8, z + 0.015), 0.0, 1)
    kit.use("slates", (0.9, 0.6, 0.46))
    for s in (-1, 1):
        rows = [[(-0.42, 1.76, s * 0.36), (0.42, 1.76, s * 0.36)], [(-0.42, 2.04, 0.0), (0.42, 2.04, 0.0)]]
        kit.surface(rows, flip=s < 0)
        kit.surface(rows, flip=s > 0)
    kit.use("timber", (0.7, 0.53, 0.38))
    for s in (-1, 1):
        ring = [(s * 0.3, 1.78, 0.3), (s * 0.3, 1.78, -0.3), (s * 0.3, 2.02, 0.0)]
        kit.add(ring, [[0, 1, 2]], [(0, 0)] * 3)
        kit.add(ring, [[2, 1, 0]], [(0, 0)] * 3)
    kit.use("bark", (0.95, 0.8, 0.5))
    with kit.at(-0.05, 1.48, 0.0):
        kit.turned([(0.16, 0.0), (0.07, 0.05), (0.0, 0.06)], 8)
    kit.use("plain", (0.45, 0.36, 0.28))
    with kit.at(0.18, 1.55, 0.12):
        _round(kit, 0.05, 0.95, 7, 5)
        kit.box((-0.1, 0.0, -0.014), (-0.03, 0.012, 0.014), 0.0)
        kit.use("plain", (0.86, 0.42, 0.22))
        with kit.at(0.022, 0.0, 0.01):
            _round(kit, 0.036, 1.0, 6, 4)


# --- the edge of the park ------------------------------------------------------------------------------------

def railings(walls, kit, x0, x1, z, fine=True):
    """Iron spears on a low wall, with pillars of brick."""
    walls.density = 0.0
    kit.density = 0.0
    walls.use("granite", (0.95, 0.92, 0.85))
    walls.box((x0, -0.1, z - 0.16), (x1, 0.42, z + 0.16), 0.0, 0)
    count = max(1, round((x1 - x0) / 4.2))
    for i in range(count + 1):
        x = x0 + (x1 - x0) * i / count
        walls.use("brick", (0.86, 0.6, 0.47))
        walls.box((x - 0.24, -0.1, z - 0.24), (x + 0.24, 1.9, z + 0.24), 0.0, 1)
        walls.use("granite", (1.0, 0.97, 0.9))
        walls.box((x - 0.3, 1.9, z - 0.3), (x + 0.3, 2.04, z + 0.3), 0.0, 0)
    kit.use("plain", IRON)
    for y in (0.62, 1.5):
        kit.box((x0, y, z - 0.018), (x1, y + 0.04, z + 0.018), 0.0, 0)
    step = 0.3 if fine else 0.42
    for x in np.arange(x0 + step / 2, x1, step):
        points = [(x - 0.016, 0.42, z), (x + 0.016, 0.42, z), (x + 0.016, 1.7, z), (x, 1.82, z), (x - 0.016, 1.7, z)]
        kit.add(points, [[0, 1, 2, 3, 4]], [(p[0], p[1]) for p in points])


def park_gate(walls, kit):
    """Two pillars with lamps, the leaves of the gate open, an arch of iron."""
    walls.density = 0.0
    kit.density = 0.0
    for s in (-1, 1):
        walls.use("brick", (0.86, 0.6, 0.47))
        walls.box((s * 2.3 - 0.4, -0.1, -0.4), (s * 2.3 + 0.4, 2.7, 0.4), 0.02, 1)
        walls.use("granite", (1.0, 0.97, 0.9))
        walls.box((s * 2.3 - 0.5, 2.7, -0.5), (s * 2.3 + 0.5, 2.9, 0.5), 0.02, 0)
        walls.box((s * 2.3 - 0.46, -0.1, -0.46), (s * 2.3 + 0.46, 0.5, 0.46), 0.02, 0)
        with kit.at(s * 2.3, 2.95, 0.0):
            kit.use("plain", GLOW, by="lamp")
            _round(kit, 0.26, 1.0, 10, 7, 0.3)
            kit.use("plain", IRON)
            kit.turned([(0.16, -0.05), (0.12, 0.08)], 8)
        with kit.at(s * 1.88, 0.0, 0.0, turn=s * 68):
            kit.use("plain", IRON)
            for i in range(9):
                x = -s * (0.1 + i * 0.2)
                kit.box((x - 0.014, 0.08, -0.014), (x + 0.014, 1.7 + 0.5 * (1 - i / 8) ** 1.5, 0.014), 0.0, 1)
            for y in (0.16, 1.0, 1.55):
                kit.box((-s * 0.05, y, -0.018), (-s * 1.75, y + 0.045, 0.018), 0.0, 0)
    kit.use("plain", IRON)
    for lift, r in ((0.0, 0.04), (0.42, 0.03)):
        kit.tube([(math.sin(a) * 2.1, 2.9 + lift + math.cos(a) * 0.9, 0) for a in np.linspace(-1.4, 1.4, 11)], r, 5)
    for a in np.linspace(-1.1, 1.1, 8):
        kit.tube([(math.sin(a) * 2.1 + 0.16 * math.cos(t), 3.11 + math.cos(a) * 0.9 + 0.16 * math.sin(t), 0)
                  for t in np.linspace(0, 2 * math.pi, 8)], 0.014, 3, caps=False)
