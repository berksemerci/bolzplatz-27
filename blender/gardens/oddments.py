# SPDX-License-Identifier: GPL-2.0-or-later
"""What lies, stands and walks about in the allotments: gnomes, hens, a
scarecrow, a hammock, a table laid for coffee and all that gardening takes.
Each stands on the origin. Imported by allotments.py."""
import math

import numpy as np

import ashore
import cargo
import crops
import furniture
import junk
import planting
import quay

SKIN = (0.9, 0.7, 0.58)
STRAW = (0.9, 0.76, 0.42)


def _ball(kit, at, r, high=1.0, sides=8, rings=5):
    with kit.at(*at):
        kit.turned([(r * math.cos(a), r * high * math.sin(a)) for a in np.linspace(-math.pi / 2, math.pi / 2, rings)],
                   sides)


def gnome(kit, kind=0):
    """Half a metre of painted clay: one reads, one has a lantern, one leans
    on a leek as tall as himself. It looks to positive z."""
    kit.density = 0.0
    coat = ((0.3, 0.46, 0.6), (0.46, 0.56, 0.3), (0.72, 0.5, 0.28))[kind % 3]
    cap = ((0.8, 0.27, 0.2), (0.86, 0.6, 0.22), (0.34, 0.42, 0.5))[kind % 3]
    kit.use("plain", (0.36, 0.28, 0.22))
    for s in (-1, 1):
        _ball(kit, (s * 0.055, 0.035, 0.05), 0.052, 0.75, 6, 4)
    kit.use("plain", coat)
    kit.turned([(0.1, 0.04), (0.125, 0.12), (0.115, 0.2), (0.07, 0.29), (0.0, 0.3)], 9)
    kit.use("plain", (0.34, 0.25, 0.18))
    kit.turned([(0.126, 0.125), (0.13, 0.135), (0.13, 0.15), (0.122, 0.16)], 9)
    kit.use("plain", SKIN)
    _ball(kit, (0.0, 0.345, 0.02), 0.07, 0.95, 8, 5)
    _ball(kit, (0.0, 0.34, 0.095), 0.021, 1.0, 5, 4)
    kit.use("plain", (0.94, 0.93, 0.9))
    with kit.at(0.0, 0.0, 0.03):
        kit.turned([(0.0, 0.17), (0.05, 0.22), (0.082, 0.32), (0.06, 0.335)], 8, squash=(1.0, 0.95))
    kit.use("plain", cap)
    kit.tube([(0.0, 0.375, 0.01), (0.0, 0.43, 0.0), (0.01, 0.5, -0.02), (0.05, 0.57, -0.05)],
             [0.082, 0.062, 0.036, 0.004], 8)
    hands = {0: ((-0.06, 0.2, 0.14), (0.06, 0.2, 0.14)), 1: ((-0.08, 0.14, 0.1), (0.17, 0.26, 0.08)),
             2: ((-0.04, 0.2, 0.13), (0.14, 0.3, 0.08))}
    for s, hand in zip((-1, 1), hands[kind % 3]):
        kit.use("plain", tuple(t * 0.92 for t in coat))
        kit.tube([(s * 0.09, 0.25, 0.01), (s * 0.13, 0.18, 0.06) if hand[1] < 0.25 else (s * 0.14, 0.22, 0.05), hand],
                 [0.034, 0.032, 0.028], 5)
        kit.use("plain", SKIN)
        _ball(kit, hand, 0.028, 1.0, 5, 4)
    if kind % 3 == 0:
        for s in (-1, 1):
            with kit.at(0.0, 0.2, 0.17, tilt=-50, roll=s * 12):
                kit.use("plain", (0.95, 0.93, 0.86))
                kit.box((0.0 if s > 0 else -0.085, -0.055, -0.006), (0.085 if s > 0 else 0.0, 0.055, 0.008), 0.0, 0)
    elif kind % 3 == 1:
        kit.use("steel", (0.28, 0.28, 0.27))
        for y in (0.13, 0.225):
            kit.box((0.145, y - 0.008, 0.06), (0.215, y + 0.008, 0.13), 0.0, 0)
        kit.use("plain", (1.0, 0.84, 0.5), "lamp")
        kit.box((0.155, 0.138, 0.07), (0.205, 0.217, 0.12), 0.0, 1)
    else:
        with kit.at(0.16, 0.0, 0.1):
            crops.leek(kit)


def hen(kit, turn=0.0, tone=(0.72, 0.4, 0.22), pecks=False, cock=False):
    """It looks to positive x."""
    kit.density = 0.0
    k = 1.22 if cock else 1.0
    with kit.at(turn=turn, scale=k):
        kit.use("plain", (0.92, 0.66, 0.24))
        for s in (-1, 1):
            kit.tube([(0.0, 0.0, s * 0.045), (0.0, 0.13, s * 0.045)], 0.009, 3)
            kit.box((-0.02, 0.0, s * 0.045 - 0.025), (0.05, 0.01, s * 0.045 + 0.025), 0.0, 0)
        kit.use("plain", tone)
        with kit.at(0.0, 0.2, 0.0, roll=-14 if pecks else 8):
            rows = [(-0.17, 0.02, 0.05), (-0.1, 0.085, 0.01), (0.0, 0.11, 0.0), (0.09, 0.08, 0.02), (0.16, 0.045, 0.06)]
            skin = [[(x, up + r * math.sin(a), r * 0.85 * math.cos(a)) for a in np.arange(8) / 8 * 2 * math.pi] for x,
                    r, up in rows]
            kit.surface(skin, closed_u=True, flip=True)
            kit.use("plain", tuple(t * 0.84 for t in tone))
            for s in (-1, 1):
                with kit.at(-0.02, 0.02, s * 0.088, roll=8):
                    kit.turned([(0.0, -0.05), (0.075, 0.0), (0.0, 0.045)], 7, squash=(1.0, 0.25))
            kit.use("plain", tuple(t * (0.5 if cock else 0.8) for t in tone) if not cock else (0.16, 0.26, 0.24))
            for i in range(5 if cock else 3):
                a = (i - (2 if cock else 1)) * 0.3
                top = (-0.32 if cock else -0.24, 0.2 + 0.05 * (2 - abs(i - 2)) if cock else 0.16, a * 0.12)
                kit.add([(-0.13, 0.06, a * 0.1 - 0.02), (-0.13, 0.06, a * 0.1 + 0.02), top], [[0, 1, 2]], [(0, 0)] * 3)
                kit.add([(-0.13, 0.06, a * 0.1 + 0.02), (-0.13, 0.06, a * 0.1 - 0.02), top], [[0, 1, 2]], [(0, 0)] * 3)
        neck = [(0.1, 0.25, 0.0), (0.18, 0.14, 0.0), (0.22, 0.055, 0.0)] if pecks else [(0.1, 0.24, 0.0),
                                                                                        (0.15, 0.33, 0.0),
                                                                                        (0.155, 0.39, 0.0)]
        kit.use("plain", tuple(min(t * 1.15, 1.0) for t in tone))
        kit.tube(neck, [0.066, 0.046, 0.04], 7)
        head = neck[-1]
        _ball(kit, head, 0.042, 1.0, 6, 4)
        kit.use("plain", (0.92, 0.68, 0.26))
        tip = (head[0] + 0.02, head[1] - 0.07, 0.0) if pecks else (head[0] + 0.08, head[1] - 0.008, 0.0)
        kit.tube([head, tip], [0.018, 0.003], 4)
        kit.use("plain", (0.84, 0.18, 0.15))
        up = 0.1 if cock else 0.065
        for s in (1, -1):
            ring = [(head[0] - 0.035, head[1] + 0.03, 0.0), (head[0] + 0.035, head[1] + 0.03, 0.0),
                    (head[0] + 0.025, head[1] + up, 0.0),
                    (head[0] - 0.03, head[1] + up * 0.9, 0.0)]
            kit.add(ring[::s], [[0, 1, 2, 3]], [(0, 0)] * 4)


def scarecrow(kit):
    """Straw in somebody's Sunday best; a rook is not impressed."""
    kit.density = 0.0
    kit.use("timber", (0.62, 0.5, 0.36))
    kit.tube([(0, -0.1, 0), (0, 1.62, 0)], 0.035, 6)
    kit.tube([(-0.82, 1.3, 0), (0.82, 1.36, 0)], 0.026, 5)
    kit.use("canvas", (0.36, 0.44, 0.56))
    for s in (-1, 1):
        kit.tube([(s * 0.1, 0.86, 0.0), (s * 0.14, 0.5, 0.02), (s * 0.16, 0.28, 0.0)], [0.1, 0.095, 0.11], 7)
        kit.use("canvas", (0.36, 0.44, 0.56))
    kit.use("canvas", (0.74, 0.34, 0.26))
    kit.turned([(0.2, 0.76), (0.22, 0.95), (0.21, 1.22), (0.13, 1.38), (0.0, 1.42)], 9, squash=(1.1, 0.7))
    for s in (-1, 1):
        kit.use("canvas", (0.74, 0.34, 0.26))
        kit.tube([(s * 0.14, 1.32, 0), (s * 0.66, 1.34 + s * 0.02, 0)], [0.1, 0.09], 7)
        kit.use("plain", STRAW)
        for i in range(7):
            a = i / 7 * 2 * math.pi
            kit.tube([(s * 0.66, 1.34 + s * 0.02, 0), (s * 0.84, 1.33 + 0.06 * math.sin(a), 0.07 * math.cos(a))],
                     [0.022, 0.006], 3)
        for i in range(5):
            a = i / 5 * 2 * math.pi
            kit.tube([(s * 0.16, 0.3, 0), (s * 0.16 + 0.06 * math.sin(a), 0.12, 0.06 * math.cos(a))], [0.02, 0.005], 3)
    # A waistcoat open over it, a scarf.
    kit.use("plain", (0.95, 0.82, 0.4))
    with kit.at(0.0, 1.4, 0.0):
        kit.turned([(0.11, -0.04), (0.14, 0.0), (0.1, 0.05)], 8)
    kit.box((0.05, 1.08, 0.13), (0.13, 1.4, 0.16), 0.0, 1)
    kit.use("canvas", (0.86, 0.74, 0.54))
    _ball(kit, (0.0, 1.57, 0.0), 0.135, 1.1, 9, 6)
    kit.use("plain", (0.24, 0.17, 0.12))
    for s in (-1, 1):
        _ball(kit, (s * 0.05, 1.6, 0.125), 0.016, 1.0, 5, 4)
    kit.tube([(-0.06, 1.52, 0.118), (0.0, 1.5, 0.13), (0.06, 1.525, 0.118)], 0.007, 3)
    kit.use("plain", (0.93, 0.5, 0.2))
    kit.tube([(0, 1.56, 0.13), (0, 1.555, 0.22)], [0.018, 0.003], 5)
    kit.use("plain", STRAW)
    kit.turned([(0.3, 1.66), (0.31, 1.675), (0.15, 1.7), (0.135, 1.84), (0.08, 1.88), (0.0, 1.885)], 12)
    kit.use("plain", (0.5, 0.24, 0.2))
    kit.turned([(0.155, 1.7), (0.15, 1.75)], 12)
    with kit.at(-0.62, 1.38, 0.0):
        furniture.pigeon(kit, False, (0.2, 0.2, 0.24))


def washing(kit, x0, x1, z, what, high=1.95):
    """A line with the washing of the day, seen from across the lane: kind,
    place along it from 0 to 1 and colour."""
    kit.density = 0.0
    for x in (x0, x1):
        kit.use("steel", (0.62, 0.65, 0.62))
        kit.tube([(x, -0.05, z), (x, high + 0.1, z)], 0.03, 5)
    way = quay.hang((x0, high, z), (x1, high, z), 0.18, 9)
    kit.rope(way, 0.01, 3)
    for kind, at, paint in what:
        x = x0 + (x1 - x0) * at
        y = float(np.interp(x, way[:, 0], way[:, 1]))
        for wide, long, shift in {"sheet": ((1.6, 1.2, 0.0),), "towel": ((0.6, 0.9, 0.0),),
                                  "shirt": ((0.56, 0.74, 0.0), (0.16, 0.44, -0.33),
                                  (0.16, 0.44, 0.33)),
                                  "small": ((0.36, 0.46, 0.0), (0.1, 0.28, -0.21), (0.1, 0.28, 0.21)),
                                  "trousers": ((0.2, 1.0, -0.12), (0.2, 1.0, 0.12))}[kind]:
            a = kit.between(0, 6)
            n = 5 if wide > 0.5 else 2
            rows = [[(x + shift + wide * (j / n - 0.5), y - long * i / 2,
                      z + 0.07 * i * math.sin(a + 5.0 * j / n)) for j in range(n + 1)]
                    for i in (2, 1, 0)]
            kit.use("canvas", paint).shade(0.04)
            kit.surface(rows)
            kit.surface([[(px, py, pz - 0.008) for px, py, pz in row] for row in rows], flip=True)


def bays(kit, count=3):
    """Where a cart leaves what all may take from: bays of old sleepers with
    compost, chips of bark and straw in them. They open to positive z."""
    kit.density = 0.0
    wide, deep = 1.9, 1.7
    long = wide * count / 2
    for y in range(3):
        kit.use("timber", (0.6, 0.48, 0.36)).shade(0.12)
        kit.box((-long - 0.08, y * 0.26, -deep - 0.14), (long + 0.08, y * 0.26 + 0.25, -deep), 0.012, 0)
        for i in range(count + 1):
            kit.use("timber", (0.6, 0.48, 0.36)).shade(0.12)
            x = -long + i * wide
            kit.box((x - 0.07, y * 0.26, -deep), (x + 0.07, y * 0.26 + 0.25, -0.1 - 0.22 * y), 0.012, 2)
    for i in range(count):
        kit.use("bark", ((0.42, 0.32, 0.25), (0.86, 0.6, 0.4), (1.0, 0.86, 0.5))[i % 3])
        high = (0.72, 0.55, 0.8)[i % 3]
        x0, rows = -long + (i + 0.5) * wide, []
        for v in range(5):
            z = -deep + deep * 1.12 * v / 4
            rows.append([(x0 + (u / 6 - 0.5) * (wide - 0.14), high * (1 - (v / 4) ** 2) * (1 - 1.2 * (u / 6 - 0.5) ** 2)
                          + (kit.between(-0.03, 0.03) if v < 4 else 0.0), z) for u in range(7)])
        kit.surface(rows[::-1])
    with kit.at(long - 0.5, 0.0, 0.35, turn=200):
        yard_fork(kit)


def yard_fork(kit):
    """A fork stuck into the ground."""
    kit.use("timber", (0.82, 0.68, 0.48))
    with kit.at(tilt=-12):
        kit.tube([(0.0, 0.3, 0.0), (0.0, 1.15, 0.0)], 0.016, 5)
        kit.box((-0.06, 1.13, -0.015), (0.06, 1.16, 0.015), 0.0, 0)
        kit.use("steel", (0.55, 0.57, 0.58))
        kit.box((-0.1, 0.28, -0.012), (0.1, 0.31, 0.012), 0.0, 0)
        for x in (-0.09, -0.03, 0.03, 0.09):
            kit.box((x - 0.006, -0.05, -0.006), (x + 0.006, 0.29, 0.006), 0.0, 1)


def straw_bale(kit):
    kit.density = 0.0
    for i in range(4):
        kit.use("plain", (0.86, 0.73, 0.43)).shade(0.09)
        kit.box((-0.45 - 0.01 * (i % 2), i * 0.09, -0.22 - 0.008 * (i % 2)),
                (0.45 + 0.01 * (i % 2), (i + 1) * 0.09, 0.22 + 0.008 * (i % 2)), 0.0, 0)
    kit.use("plain", (0.72, 0.5, 0.28))
    for x in (-0.2, 0.2):
        kit.box((x - 0.01, -0.005, -0.236), (x + 0.01, 0.366, 0.236), 0.0, 1)
    kit.use("plain", STRAW)
    for i in range(16):
        a, c = kit.between(-0.42, 0.42), kit.between(0.05, 0.36)
        kit.tube([(a, c, 0.2), (a + kit.between(-0.1, 0.1), c + kit.between(-0.07, 0.05), 0.27)], [0.008, 0.003], 3,
                 caps=False)


def pumpkin_heap(kit):
    """The pride of the autumn on two bales of straw."""
    straw_bale(kit)
    with kit.at(0.95, 0.0, 0.1, turn=14):
        straw_bale(kit)
    kit.use("plain")
    orange, pale, green = (0.93, 0.5, 0.15), (0.95, 0.72, 0.36), (0.46, 0.54, 0.34)
    for x, y, z, r, tone, flat in ((-0.2, 0.36, 0.0, 0.24, orange, 0.74), (0.3, 0.36, 0.02, 0.17, pale, 0.7),
                                   (0.9, 0.36, 0.1, 0.27, orange, 0.8),
                                   (1.32, 0.36, 0.1, 0.13, green, 0.7), (-0.2, 0.0, 0.62, 0.29, orange, 0.7),
                                   (0.4, 0.0, 0.58, 0.2, green, 0.66),
                                   (0.86, 0.0, 0.72, 0.24, orange, 0.76), (1.36, 0.0, 0.6, 0.18, pale, 0.72),
                                   (0.14, 0.0, 0.96, 0.14, pale, 0.7),
                                   (1.12, 0.0, 1.06, 0.12, orange, 0.72)):
        crops.gourd(kit, (x, y, z), r, tone, flat)


def basket(kit, what="mixed"):
    """Wicker with the harvest in it."""
    kit.density = 0.0
    kit.use("rope", (0.86, 0.66, 0.42))
    kit.turned([(0.17, 0.0), (0.21, 0.2), (0.225, 0.2), (0.2, 0.17), (0.0, 0.15)], 12, squash=(1.25, 0.85))
    bow = [(math.cos(a) * 0.25, 0.19 + math.sin(a) * 0.22, 0.0) for a in np.linspace(0, math.pi, 8)]
    kit.tube(bow, 0.012, 4)
    kit.use("plain")
    tones = ((0.86, 0.2, 0.15), (0.93, 0.55, 0.2), (0.55, 0.7, 0.3), (0.9, 0.84, 0.62))
    for i in range(13):
        a = i * planting.TURN
        r = 0.16 * math.sqrt((i + 0.5) / 13)
        planting.tint(kit, tones[i % 4] if what == "mixed" else tones[0], 0.08)
        _ball(kit, (math.sin(a) * r * 1.2, 0.21 + 0.03 * (1 - r / 0.16), math.cos(a) * r * 0.8), 0.05, 0.9, 6, 4)


def hand_pump(kit):
    """A slim pump on a slab, its bucket under the spout to positive z."""
    kit.density = 0.0
    kit.use("concrete", (0.88, 0.85, 0.78))
    kit.box((-0.45, -0.05, -0.4), (0.45, 0.07, 0.75), 0.025, 0)
    kit.use("plain", (0.22, 0.42, 0.36))
    kit.turned([(0.15, 0.06), (0.15, 0.1), (0.07, 0.16), (0.06, 0.78), (0.1, 0.82), (0.1, 1.1), (0.12, 1.12),
                (0.12, 1.16), (0.05, 1.22),
                (0.025, 1.34), (0.04, 1.38), (0.0, 1.43)], 10)
    kit.tube([(0, 0.96, 0.08), (0, 0.97, 0.24), (0, 0.88, 0.32), (0, 0.8, 0.33)], [0.045, 0.04, 0.036, 0.04], 7)
    kit.use("steel", (0.34, 0.34, 0.33))
    kit.tube([(0.0, 1.24, 0.0), (0.1, 1.33, -0.06), (0.34, 1.2, -0.2), (0.44, 0.84, -0.26)],
             [0.018, 0.02, 0.017, 0.024], 5)
    with kit.at(0.0, 0.07, 0.36):
        junk.bucket(kit)


def coffee_table(kit, by="accent"):
    """Laid for coffee under a parasol: a cloth, a pot, cups and a cake with a
    slice taken."""
    kit.density = 0.0
    kit.use("timber", (0.8, 0.66, 0.5))
    for s in (-1, 1):
        for a in (-1, 1):
            kit.beam((s * 0.55, 0.0, a * 0.36), (s * 0.5, 0.7, a * 0.3), 0.05, 0.05, 0.0)
    # The cloth hangs over the edge in checks.
    n, m = 10, 6
    for i in range(n):
        for j in range(m):
            tone = (0.95, 0.93, 0.87) if (i + j) % 2 else (0.84, 0.45, 0.4)
            kit.use("canvas", tone, size=0.5)
            x0, x1 = -0.75 + 1.5 * i / n, -0.75 + 1.5 * (i + 1) / n
            z0, z1 = -0.45 + 0.9 * j / m, -0.45 + 0.9 * (j + 1) / m
            kit.add([(x0, 0.735, z1), (x1, 0.735, z1), (x1, 0.735, z0), (x0, 0.735, z0)], [[0, 1, 2, 3]],
                    [(0, 0), (0.1, 0), (0.1, 0.1), (0, 0.1)])
        for z, turn in ((0.45, 1), (-0.45, -1)):
            x0, x1 = -0.75 + 1.5 * i / n, -0.75 + 1.5 * (i + 1) / n
            kit.use("canvas", (0.95, 0.93, 0.87) if i % 2 else (0.84, 0.45, 0.4), size=0.5)
            ring = [(x0, 0.57, z + 0.02 * turn), (x1, 0.57, z + 0.02 * turn), (x1, 0.735, z), (x0, 0.735, z)]
            kit.add(ring[::turn], [[0, 1, 2, 3]], [(0, 0)] * 4)
    for s in (-1, 1):
        kit.use("canvas", (0.9, 0.7, 0.64), size=0.5)
        ring = [(s * 0.77, 0.57, 0.45), (s * 0.77, 0.57, -0.45), (s * 0.75, 0.735, -0.45), (s * 0.75, 0.735, 0.45)]
        kit.add(ring[::s], [[0, 1, 2, 3]], [(0, 0)] * 4)
    kit.use("plain", (0.95, 0.94, 0.9))
    for x, z in ((-0.5, 0.24), (0.48, 0.24), (-0.46, -0.26), (0.5, -0.26)):
        with kit.at(x, 0.737, z):
            kit.turned([(0.0, 0.0), (0.08, 0.01), (0.035, 0.014), (0.05, 0.08), (0.04, 0.08), (0.0, 0.05)], 8)
    with kit.at(-0.18, 0.737, -0.16):
        kit.use("plain", (0.32, 0.48, 0.62))
        kit.turned([(0.05, 0.0), (0.09, 0.06), (0.08, 0.16), (0.045, 0.22), (0.05, 0.235), (0.0, 0.28)], 9)
        kit.tube([(0.07, 0.07, 0), (0.15, 0.13, 0), (0.17, 0.21, 0)], [0.025, 0.017, 0.013], 5)
        kit.tube([(-0.07, 0.18, 0), (-0.15, 0.16, 0), (-0.14, 0.07, 0), (-0.08, 0.05, 0)], 0.011, 4)
    with kit.at(0.16, 0.737, 0.06):
        kit.use("plain", (0.95, 0.94, 0.9))
        kit.turned([(0.0, 0.0), (0.19, 0.012), (0.19, 0.02), (0.0, 0.02)], 12)
        kit.use("plain", (0.82, 0.6, 0.32))
        kit.turned([(0.15, 0.02), (0.15, 0.09), (0.0, 0.095)], 10, 40.0, 300.0)
        kit.use("plain", (0.78, 0.2, 0.2))
        for i in range(8):
            a = math.radians(60 + i * 36)
            _ball(kit, (math.sin(a) * 0.105, 0.1, math.cos(a) * 0.105), 0.02, 1.0, 5, 4)
    for x, z, turn in ((-0.55, 0.92, 180), (0.5, 0.95, 172), (-0.5, -0.9, 8), (1.25, -0.1, -84)):
        with kit.at(x, 0.0, z, turn=turn):
            ashore.chair(kit, ((0.93, 0.91, 0.84), "own"))
    with kit.at(-0.05, 0.0, -0.1):
        ashore.parasol(kit, by)


def hammock(kit, long=3.3):
    """Hung between two posts that stand along x, with a pillow and a book."""
    kit.density = 0.0
    half = long / 2
    for s in (-1, 1):
        kit.use("timber", (0.66, 0.52, 0.38))
        kit.tube([(s * half, -0.1, 0), (s * (half + 0.14), 1.55, 0)], 0.055, 6)
        end = (s * half * 0.62, 0.82, 0.0)
        for z in np.linspace(-0.4, 0.4, 6):
            kit.use("rope", (0.9, 0.86, 0.76))
            kit.tube([(s * (half + 0.1), 1.36, 0.0), (end[0], end[1] + 0.06, z)], 0.006, 3, caps=False)
        kit.use("timber", (0.7, 0.56, 0.4))
        kit.tube([(end[0], end[1] + 0.06, -0.45), (end[0], end[1] + 0.06, 0.45)], 0.018, 5)
    xs, zs = np.linspace(-half * 0.62, half * 0.62, 11), np.linspace(-0.44, 0.44, 7)

    def deep(x, z):
        out = (x / (half * 0.62)) ** 2
        return 0.88 - 0.36 * (1 - out) + 0.55 * z * z * (1 - 0.6 * out)

    for j in range(6):
        kit.use("canvas", ((0.95, 0.92, 0.84), (0.36, 0.55, 0.62), (0.93, 0.74, 0.4))[j % 3])
        rows = [[(x, deep(x, z), z) for x in xs] for z in (zs[j + 1], zs[j])]
        kit.surface(rows)
        kit.surface([[(x, y - 0.008, z) for x, y, z in row] for row in rows], flip=True)
    kit.use("canvas", (0.95, 0.94, 0.9))
    junk.pillow(kit, (-half * 0.44, 0.78, 0.0), (0.42, 0.13, 0.5), 0.3)
    kit.use("plain", (0.72, 0.26, 0.24))
    with kit.at(0.25, deep(0.25, 0.1) + 0.03, 0.1, turn=30, roll=6):
        kit.box((-0.1, 0.0, -0.14), (0.1, 0.03, 0.14), 0.0, 2)


def bunting(kit, start, end, sag=0.35, count=14, seed=0):
    """Small flags of cloth on a line."""
    kit.density = 0.0
    path = quay.hang(start, end, sag, count + 1)
    kit.rope(path, 0.006, 3, paint=(0.92, 0.9, 0.84))
    tones = ((0.84, 0.34, 0.28), (0.95, 0.93, 0.87), (0.95, 0.76, 0.36), (0.4, 0.58, 0.62), (0.56, 0.68, 0.42))
    for i, (a, c) in enumerate(zip(path, path[1:])):
        kit.use("canvas", tones[(i + seed) % 5], size=0.5)
        p, q = a * 0.86 + c * 0.14, a * 0.14 + c * 0.86
        low = (a + c) / 2 + (0.0, -0.24, kit.between(-0.05, 0.05))
        for ring in ([p, low, q], [q, low, p]):
            kit.add(ring, [[0, 1, 2]], [(0, 0), (0.1, 0.2), (0.2, 0)])


def bulbs(kit, start, end, sag=0.3, count=11):
    kit.density = 0.0
    path = quay.hang(start, end, sag, count)
    kit.rope(path, 0.008, 3, paint=(0.3, 0.3, 0.3))
    for at in path[1:-1]:
        kit.use("plain", (1.0, 0.84, 0.55), "lamp")
        with kit.at(*at):
            kit.turned([(0.0, -0.12), (0.042, -0.07), (0.028, -0.01), (0.0, 0.0)], 5)


def bird_house(kit, tone=(0.86, 0.5, 0.36), high=1.9):
    """A house with a round door on a pole."""
    kit.density = 0.0
    kit.use("timber", (0.66, 0.52, 0.38))
    kit.tube([(0, -0.1, 0), (0, high, 0)], 0.032, 5)
    with kit.at(0.0, high, 0.0, turn=-14):
        kit.use("plain", tone)
        kit.prism([(-0.14, 0.0), (0.14, 0.0), (0.14, 0.26), (0.0, 0.4), (-0.14, 0.26)], -0.13, 0.13, 0.0)
        kit.use("plain", (0.36, 0.34, 0.32))
        for s in (-1, 1):
            kit.beam((s * 0.2, 0.2, 0.0), (0.0, 0.42, 0.0), 0.34, 0.025, 0.0)
        kit.use("plain", (0.1, 0.08, 0.07))
        with kit.at(0.0, 0.2, 0.132, tilt=90):
            kit.disc(0.04, 0.0, 9)
        kit.use("timber", (0.7, 0.56, 0.4))
        kit.tube([(0, 0.11, 0.12), (0, 0.11, 0.21)], 0.01, 4)


def tools(kit):
    """A fork, a spade, a rake and a hoe lean side by side."""
    for i, what in enumerate((furniture.spade, furniture.rake, _hoe, furniture.spade)):
        with kit.at(i * 0.3, 0.0, kit.between(0.0, 0.05), roll=kit.between(-4, 4)):
            what(kit)


def _hoe(kit):
    with kit.at(tilt=-9):
        kit.use("timber", (0.84, 0.7, 0.5))
        kit.tube([(0, 0.0, 0), (0, 1.5, 0)], 0.014, 4)
        kit.use("steel", (0.5, 0.52, 0.52))
        kit.box((-0.09, 1.45, 0.0), (0.09, 1.49, 0.15), 0.0, 0)


def water_butt(kit):
    """A barrel under the gutter with a can beside it."""
    cargo.barrel(kit)
    kit.density = 0.0
    kit.use("plain", (0.2, 0.3, 0.32), "glass")
    kit.disc(0.24, 0.84, 12)
    with kit.at(0.48, 0.0, 0.2, turn=-60):
        furniture.watering_can(kit)


def barrow(kit, pumpkins=False):
    furniture.wheelbarrow(kit, (0.44, 0.33, 0.22) if not pumpkins else (0.8, 0.7, 0.42))
    if pumpkins:
        kit.use("plain")
        for x, y, z, r in ((0.05, 0.56, 0.08, 0.17), (-0.24, 0.56, -0.05, 0.15), (0.02, 0.58, -0.2, 0.12)):
            crops.gourd(kit, (x, y, z), r)


def sand_pit(kit):
    """Planks around sand, a bucket, a spade and a cake of sand."""
    kit.density = 0.0
    for box in ((-0.9, -0.03, 0.62, 0.9, 0.17, 0.72), (-0.9, -0.03, -0.72, 0.9, 0.17, -0.62),
                (-0.9, -0.03, -0.62, -0.8, 0.17, 0.62),
                (0.8, -0.03, -0.62, 0.9, 0.17, 0.62)):
        kit.use("timber", (0.82, 0.68, 0.5)).shade(0.06)
        kit.box(box[:3], box[3:], 0.01)
    kit.use("plaster", (0.96, 0.86, 0.62))
    n = 6
    rows = [[(-0.8 + 1.6 * i / n, 0.09 + 0.05 * math.sin(i * 2.1 + j), 0.62 - 1.24 * j / 4) for i in range(n + 1)]
            for j in range(5)]
    kit.surface(rows)
    with kit.at(0.3, 0.1, 0.1):
        kit.turned([(0.11, 0.0), (0.085, 0.14), (0.0, 0.14)], 8)
    with kit.at(-0.3, 0.1, 0.15):
        kit.use("plain", (0.85, 0.3, 0.24))
        kit.turned([(0.0, 0.0), (0.07, 0.0), (0.1, 0.17), (0.09, 0.17), (0.0, 0.04)], 9)
    kit.use("plain", (0.95, 0.78, 0.3))
    kit.tube([(-0.02, 0.12, -0.2), (0.3, 0.2, -0.28)], 0.014, 4)
    kit.box((-0.14, 0.1, -0.25), (0.0, 0.125, -0.15), 0.0, 0)
    with kit.at(0.55, 0.12, -0.3):
        junk.football(kit, 0.12)
