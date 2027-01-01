# SPDX-License-Identifier: GPL-2.0-or-later
"""What the market sells: each kind laid out on the counter of a stall, which
reaches from x -1.45 to 1.45. The counter falls towards positive z, where the
customers stand. Imported by market_stalls.py."""
import math

import numpy as np

import green
import homes

WOOD = (0.8, 0.66, 0.48)
WICKER = (0.76, 0.56, 0.36)


def ball(kit, x, y, z, r, tone=None, squash=1.0, sides=8):
    """A fruit in a heap: nobody sees it from below."""
    if tone is not None:
        kit.use("plain", tone).shade(0.1)
    with kit.at(x, y, z, turn=kit.between(0, 60), tilt=kit.between(-14, 14)):
        kit.turned([(r * 0.86, -r * 0.5 * squash), (r, r * 0.12 * squash), (r * 0.72, r * 0.68 * squash),
                    (0.0, r * 0.92 * squash)], sides)


def tray(kit, x, z, wide, deep, high=0.13, tone=WOOD):
    """A flat crate of thin boards, open on top."""
    kit.use("plain", tone).shade(0.12)
    a, c, e, f = x - wide / 2, x + wide / 2, z - deep / 2, z + deep / 2
    t = 0.016
    out = [(a, e), (a, f), (c, f), (c, e)]
    inn = [(a + t, e + t), (a + t, f - t), (c - t, f - t), (c - t, e + t)]
    points = [(x_, y, z_) for ring, y in ((out, 0.0), (out, high), (inn, high), (inn, 0.02)) for x_, z_ in ring]
    faces, uv = [], []
    for k, (y0, y1) in enumerate(((0.0, high), (0.0, t), (high, 0.02))):
        for i in range(4):
            j = (i + 1) % 4
            faces.append([4 * k + i, 4 * k + j, 4 * k + 4 + j, 4 * k + 4 + i])
            long = deep if i % 2 == 0 else wide
            uv += [(0, y0), (long, y0), (long, y1), (0, y1)]
    kit.add(points, faces + [[12, 13, 14, 15]], uv + [(0, 0), (0, deep), (wide, deep), (wide, 0)])
    if kit.coarse:
        return
    # The gap between its two boards.
    kit.use("plain", tuple(k * 0.55 for k in tone))
    kit.add([(a + 0.02, high * 0.42, f + 0.002), (c - 0.02, high * 0.42, f + 0.002), (c - 0.02, high * 0.52, f + 0.002),
             (a + 0.02, high * 0.52, f + 0.002)], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 0.1), (0, 0.1)])


def heap(kit, x, z, wide, deep, r, tones, base=0.1, rise=0.06, squash=1.0, sides=8):
    """Round things piled in a tray: as many as one sees, and fewer and
    larger ones on stalls nobody comes close to."""
    if kit.coarse:
        r *= 1.3
    nx, nz = max(1, int(wide / (r * 1.95))), max(1, int(deep / (r * 1.85)))
    for j in range(nz):
        for i in range(nx - (j % 2)):
            u = (i + 0.5 + 0.5 * (j % 2)) / nx - 0.5
            v = (j + 0.5) / nz - 0.5
            up = rise * (1 - (2 * u) ** 2) * (1 - (2 * v) ** 2)
            ball(kit, x + u * wide * 0.94, base + up + kit.between(0, r * 0.3), z + v * deep * 0.94, r,
                 tones[int(kit.rng.integers(len(tones)))], squash, sides)


APPLES, GREENS, ORANGES = [(0.74, 0.2, 0.15), (0.8, 0.3, 0.17)], [(0.56, 0.68, 0.26), (0.66, 0.72, 0.32)], \
    [(0.93, 0.55, 0.18), (0.9, 0.49, 0.14)]
LEMONS, PLUMS, PEARS = [(0.94, 0.82, 0.3)], [(0.36, 0.24, 0.4), (0.42, 0.26, 0.4)], [(0.76, 0.74, 0.36), (0.8, 0.68,
        0.34)]
TOMATOES, ONIONS, POTATOES = [(0.82, 0.24, 0.15)], [(0.76, 0.5, 0.28), (0.8, 0.56, 0.34)], [(0.72, 0.57, 0.38)]


def fruit(kit, first=0):
    """Apples, oranges, pears, lemons and plums in three steps of trays."""
    kinds = [(APPLES, 0.043), (ORANGES, 0.046), (GREENS, 0.043), (PEARS, 0.045), (LEMONS, 0.04), (ORANGES, 0.046),
             (PLUMS, 0.034), (APPLES, 0.043), (PEARS, 0.045), (GREENS, 0.043), (TOMATOES, 0.041), (LEMONS, 0.04)]
    n = first
    for row, (z, up) in enumerate(((0.3, 0.0), (-0.12, 0.15), (-0.54, 0.3))):
        for i in range(4):
            x = -1.08 + i * 0.72
            with kit.at(0.0, up, 0.0):
                tray(kit, x, z, 0.68, 0.4)
                tones, r = kinds[n % len(kinds)]
                heap(kit, x, z, 0.64, 0.37, r * 1.28, tones)
            n += 1


def cabbage(kit, x, y, z, r=0.13, tone=(0.62, 0.76, 0.46)):
    with kit.at(x, y, z, turn=kit.between(0, 360), tilt=kit.between(-16, 16)):
        kit.use("plain", tone).shade(0.08)
        kit.turned([(0.0, -r * 0.7), (r * 0.8, -r * 0.3), (r * 0.82, r * 0.35), (r * 0.4, r * 0.75), (0.0,
                r * 0.82)][1:], 8)
        for i in range(4):
            a = i * 90
            kit.use("plain", tuple(t * 0.8 for t in tone)).shade(0.1)
            with kit.at(turn=a):
                kit.surface([[(-r * 0.3, -r * 0.6, r * 0.45), (r * 0.3, -r * 0.6, r * 0.45)],
                             [(-r * 0.7, 0.0, r * 0.98), (r * 0.7, 0.0, r * 0.98)],
                             [(-r * 0.45, r * 0.5, r * 1.12), (r * 0.45, r * 0.5, r * 1.12)]])


def pumpkin(kit, x, y, z, r=0.2, tone=(0.88, 0.5, 0.18)):
    with kit.at(x, y, z, turn=kit.between(0, 360)):
        kit.use("plain", tone).shade(0.08)
        rows = []
        for h, w in ((0.04, 0.35), (0.16, 0.85), (0.5, 1.0), (0.86, 0.84), (1.0, 0.4), (0.92, 0.1)):
            rows.append([(math.sin(a) * r * w * (1.0 if j % 2 else 0.9), h * r * 1.25,
                          math.cos(a) * r * w * (1.0 if j % 2 else 0.9))
                         for j, a in enumerate(np.linspace(0, 2 * math.pi, 15)[:-1])])
        kit.surface(rows, closed_u=True)
        kit.use("plain", (0.45, 0.46, 0.26))
        kit.tube([(0, r * 1.1, 0), (0.02, r * 1.4, 0.01), (0.05, r * 1.5, 0.02)], [0.03, 0.02, 0.018], 5)


def _bunch(kit, x, z, tone, long=0.24, wide=0.05, leaf=(0.45, 0.62, 0.32), y=0.12):
    """Carrots or leeks side by side, with what grows on them."""
    for i in range(5):
        with kit.at(x - 0.1 + i * 0.05, y + 0.02 * (i % 2), z, turn=kit.between(-5, 5)):
            kit.use("plain", tone).shade(0.1)
            kit.tube([(0, 0, -long / 2), (0, 0, long / 2)], [wide * 0.5, wide * 0.18], 5)
    kit.use("moss", (0.85, 1.0, 0.7))
    for i in range(3):
        with kit.at(x - 0.08 + i * 0.08, y + 0.03, z - long / 2 - 0.06, tilt=60):
            kit.turned([(0.0, -0.08), (0.06, 0.0), (0.0, 0.1)], 5)


def greens(kit):
    """Cabbages, pumpkins, carrots, leeks, tomatoes, onions, potatoes."""
    for i, tone in enumerate(((0.62, 0.76, 0.46), (0.5, 0.33, 0.46), (0.66, 0.78, 0.5))):
        x = -1.1 + i * 0.66
        with kit.at(0.0, 0.24, 0.0):
            tray(kit, x, -0.45, 0.62, 0.5, 0.12)
            for dx, dz in ((-0.16, -0.12), (0.14, -0.14), (-0.13, 0.11), (0.17, 0.1), (0.0, 0.0))[:5 - 2 * kit.coarse]:
                cabbage(kit, x + dx, 0.15 + (0.09 if dx == 0.0 else 0.0), -0.45 + dz, 0.125, tone)
    for x, z, r in ((0.94, -0.5, 0.2), (1.26, -0.3, 0.17), (1.02, -0.1, 0.16)):
        pumpkin(kit, x, 0.16 - z * 0.05, z, r, (0.88, 0.5, 0.18) if r > 0.165 else (0.86, 0.66, 0.34))
    for i, (tones, r) in enumerate(((TOMATOES, 0.048), (ONIONS, 0.05), (POTATOES, 0.052))):
        x = -1.1 + i * 0.62
        tray(kit, x, 0.24, 0.58, 0.4)
        heap(kit, x, 0.24, 0.54, 0.37, r, tones, squash=0.85 if i else 1.0)
    tray(kit, 0.9, 0.3, 0.88, 0.34, 0.1)
    for i in range(3):
        _bunch(kit, 0.62 + i * 0.28, 0.3, (0.9, 0.5, 0.2) if i != 1 else (0.9, 0.92, 0.82))


def cheese(kit):
    """Wheels of cheese, whole and cut, in steps, and a few small ones."""
    rinds = [(0.9, 0.72, 0.34), (0.8, 0.56, 0.26), (0.93, 0.84, 0.6), (0.72, 0.3, 0.2)]
    for x, n, r in ((-1.12, 3, 0.21), (-0.62, 2, 0.24), (1.1, 3, 0.2)):
        for i in range(n):
            with kit.at(x + kit.between(-0.01, 0.01), 0.14 + i * 0.115, -0.5, turn=kit.between(0, 90)):
                kit.use("plain", rinds[(n + i) % 3]).shade(0.06)
                kit.turned([(0.0, 0.0), (r - 0.02, 0.0), (r, 0.025), (r, 0.085), (r - 0.02, 0.11), (0.0, 0.11)][1:], 12)
    # One stands on its rim, so that one sees how large it is.
    with kit.at(0.24, 0.43, -0.62, tilt=78):
        kit.use("plain", rinds[1])
        kit.turned([(0.0, -0.06), (0.27, -0.06), (0.29, -0.03), (0.29, 0.04), (0.27, 0.06), (0.0, 0.06)], 18)
        kit.use("plain", (0.95, 0.86, 0.6))
        kit.turned([(0.2, 0.061), (0.0, 0.063)], 18)
    for x, r, tone, part in ((-0.98, 0.2, 0, 250), (-0.42, 0.18, 2, 200), (0.1, 0.19, 3, 300), (0.62, 0.18, 1, 230)):
        with kit.at(x, 0.02, 0.14, turn=140):
            kit.use("plain", WOOD)
            kit.turned([(0.0, 0.0), (r + 0.05, 0.0), (r + 0.05, 0.02), (0.0, 0.02)], 12)
            kit.use("plain", rinds[tone])
            kit.turned([(r - 0.01, 0.02), (r, 0.035), (r, 0.1), (r - 0.01, 0.115)], 12, 0.0, part)
            kit.use("plain", (0.95, 0.85, 0.56))
            kit.turned([(r - 0.01, 0.115), (0.0, 0.116)], 12, 0.0, part)
            for a in (0.0, part):
                q = math.radians(a)
                ring = [(0, 0.02, 0), (math.sin(q) * r, 0.02, math.cos(q) * r), (math.sin(q) * r, 0.11,
                        math.cos(q) * r),
                        (0, 0.115, 0)]
                kit.add(ring, [[0, 1, 2, 3]], [(0, 0), (r, 0), (r, 0.1), (0, 0.1)])
                kit.add(ring[::-1], [[0, 1, 2, 3]], [(0, 0), (r, 0), (r, 0.1), (0, 0.1)])
    for i in range(7):
        with kit.at(1.05 + 0.13 * (i % 3), 0.02 + 0.06 * (i // 5), 0.02 + 0.14 * (i // 3 % 2) + 0.07 * (i // 5)):
            kit.use("plain", (0.95, 0.92, 0.84)).shade(0.04)
            kit.turned([(0.055, 0.0), (0.055, 0.055), (0.0, 0.056)], 9)


def bread(kit):
    """Loaves in baskets, sticks of bread upright, buns and plaited loaves."""
    for i in range(4):
        x = -1.08 + i * 0.72
        with kit.at(0.0, 0.0, 0.16):
            tray(kit, x, 0.0, 0.62, 0.46, 0.12, WICKER)
            if i % 2 == 0:
                for k in range(4):
                    with kit.at(x + kit.between(-0.03, 0.03), 0.07 + 0.04 * (k % 2), -0.16 + k * 0.105,
                                turn=kit.between(-6, 6)):
                        green.loaf(kit, 0.48)
            else:
                heap(kit, x, 0.0, 0.58, 0.42, 0.062, [(0.8, 0.52, 0.26), (0.74, 0.45, 0.2), (0.86, 0.62, 0.36)], 0.1,
                     0.05, 0.75)
    for i in range(5):
        for k in range(2):
            with kit.at(-1.15 + i * 0.37, 0.16 + 0.0 * k, -0.34 - k * 0.3, turn=kit.between(0, 90)):
                kit.use("plaster", (0.72, 0.44, 0.2)).shade(0.14)
                kit.turned([(0.0, 0.0), (0.13, 0.01), (0.165, 0.06), (0.12, 0.13), (0.0, 0.155)], 9)
                kit.use("plaster", (0.93, 0.8, 0.58))
                for a in (0, 90):
                    with kit.at(turn=a):
                        kit.box((-0.09, 0.135, -0.008), (0.09, 0.158, 0.008), 0.0, 0)
    with kit.at(0.95, 0.1, -0.45):
        kit.use("netting", WICKER)
        kit.turned([(0.17, 0.0), (0.2, 0.34), (0.19, 0.34), (0.16, 0.02), (0.0, 0.02)], 10)
        for i in range(9):
            a = i * 2.4
            r = 0.11 * math.sqrt(i / 9)
            with kit.at(math.sin(a) * r, 0.05, math.cos(a) * r, tilt=kit.between(-9, 9), roll=kit.between(-9, 9)):
                kit.use("plaster", (0.82, 0.55, 0.28)).shade(0.12)
                kit.turned([(0.0, 0.0), (0.03, 0.02), (0.034, 0.55), (0.0, 0.62)], 5)


def _one_fish(kit, long, tone):
    kit.use("steel", tone).shade(0.1)
    rows = []
    for t, r, w in ((0.0, 0.01, 0.01), (0.12, 0.09, 0.05), (0.35, 0.13, 0.07), (0.65, 0.09, 0.05), (0.85, 0.035, 0.02)):
        rows.append([(long * (t - 0.5), 0.02 + math.sin(a) * w * long * 0.5, math.cos(a) * r * long * 0.9)
                     for a in np.linspace(0, 2 * math.pi, 7)[:-1]])
    kit.surface(rows, closed_u=True, flip=True)
    x = long * 0.35
    kit.add([(x, 0.02, 0.0), (x + long * 0.17, 0.02, long * 0.11), (x + long * 0.11, 0.02, 0.0),
             (x + long * 0.17, 0.02, -long * 0.11)], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])


def fish(kit):
    """Fish on ice, with lemons and a pair of scales."""
    kit.use("plaster", (0.72, 0.79, 0.85))
    rows = []
    for z in np.linspace(0.46, -0.72, 8):
        rows.append([(x, 0.07 + (0.11 if z < -0.15 else 0.0) + kit.between(0.0, 0.035) * (abs(x) < 1.3), z)
                     for x in np.linspace(-1.42, 1.42, 15)])
    kit.surface(rows)
    kit.use("steel", (0.8, 0.82, 0.83))
    for low, top in (((-1.45, 0.0, 0.46), (1.45, 0.11, 0.48)), ((-1.45, 0.0, -0.74), (-1.42, 0.16, 0.48)),
                     ((1.42, 0.0, -0.74), (1.45, 0.16, 0.48))):
        kit.box(low, top, 0.0)
    silver, pink, dark = (0.72, 0.77, 0.82), (0.85, 0.6, 0.52), (0.46, 0.52, 0.55)
    for x0, count, long, tone, z in ((-1.28, 5, 0.42, silver, 0.2), (-0.35, 4, 0.46, pink, 0.2), (0.55, 6, 0.34,
            dark, 0.2),
                                     (-1.2, 3, 0.62, dark, -0.45), (-0.2, 3, 0.66, silver, -0.45), (0.8, 3, 0.58,
                                     pink, -0.45)):
        for i in range(count):
            with kit.at(x0 + i * long * 0.34, 0.12 + (0.11 if z < 0 else 0.0), z + kit.between(-0.03, 0.03),
                        turn=62 + kit.between(-7, 7)):
                _one_fish(kit, long, tone)
    for i in range(6):
        ball(kit, -0.52 + i * 0.28, 0.13, -0.1, 0.035, (0.94, 0.82, 0.3))


def _jug(kit, r, tone, by="own", handle=True):
    kit.use("plain", tone, by)
    kit.turned([(0.0, 0.0), (r * 0.62, 0.0), (r, r * 0.9), (r * 0.8, r * 1.7), (r * 0.42, r * 2.1), (r * 0.5, r * 2.5),
                (r * 0.3, r * 2.3), (0.0, r * 2.2)], 9)
    if handle:
        kit.tube([(r * 0.45, r * 2.35, 0), (r * 1.05, r * 2.1, 0), (r * 0.95, r * 1.3, 0)], r * 0.1, 4)


def _bowl(kit, r, tone, by="own"):
    kit.use("plain", tone, by)
    kit.turned([(0.0, 0.0), (r * 0.45, 0.0), (r * 0.85, r * 0.35), (r, r * 0.62), (r * 0.92, r * 0.62), (0.0,
            r * 0.16)],
               10)


CLAY, CREAM, SLIP = (0.74, 0.45, 0.31), (0.92, 0.87, 0.76), (0.42, 0.55, 0.62)


def pottery(kit):
    """Jugs, bowls and plates in glazes of few colours."""
    tones = [CLAY, CREAM, SLIP, CLAY, (0.5, 0.58, 0.46), CREAM]
    for i in range(7):
        with kit.at(-1.25 + i * 0.41, 0.19, -0.6, turn=kit.between(-40, 220)):
            _jug(kit, kit.between(0.12, 0.155), tones[i % 6])
    for i in range(6):
        r = kit.between(0.14, 0.18)
        with kit.at(-1.18 + i * 0.47, 0.1, -0.18):
            for k in range(1 + i % 3):
                with kit.at(0, k * r * 0.24, 0):
                    _bowl(kit, r, tones[(i + 2) % 6])
    for i in range(8):
        with kit.at(-1.3 + i * 0.37, 0.01, 0.24 + 0.03 * (i % 2), turn=kit.between(0, 300)):
            if i % 3 == 0:
                _jug(kit, 0.085, tones[(i // 3 + 1) % 6])
            elif i % 3 == 1:
                kit.use("plain", tones[(i + 1) % 6])
                kit.turned([(0.05, 0.0), (0.055, 0.1), (0.045, 0.1), (0.04, 0.02), (0.0, 0.02)], 9)
                kit.tube([(0.05, 0.085, 0), (0.095, 0.07, 0), (0.05, 0.02, 0)], 0.008, 4)
            else:
                _bowl(kit, 0.1, tones[i % 6])
    # Plates that lean against the post at the back.
    for x, tone in ((-0.9, SLIP), (-0.1, CREAM), (0.7, CLAY)):
        with kit.at(x, 0.58, -0.82, tilt=74):
            kit.use("plain", tone)
            kit.turned([(0.0, 0.0), (0.1, 0.0), (0.19, 0.03), (0.18, 0.035), (0.1, 0.01), (0.0, 0.01)][::1], 14)


def baskets(kit):
    """Baskets in all sizes, on the counter and hung under the roof."""
    def basket(r, tall, tone, handle=True):
        kit.use("netting", tone).shade(0.12)
        kit.turned([(0.0, 0.0), (r * 0.8, 0.0), (r, tall), (r * 1.04, tall + 0.02), (r * 0.94, tall + 0.02),
                    (r * 0.74, 0.03), (0.0, 0.03)], 11)
        if handle:
            kit.use("plain", tuple(t * 0.86 for t in tone))
            kit.tube([(-r * math.cos(a), tall + r * 0.95 * math.sin(a), 0.0) for a in np.linspace(0, math.pi, 7)],
                     0.014, 4)
    tones = [(0.84, 0.64, 0.42), (0.72, 0.5, 0.32), (0.9, 0.76, 0.54), (0.62, 0.43, 0.3)]
    for i, (x, z, r, tall) in enumerate(((-1.15, -0.5, 0.24, 0.26), (-0.55, -0.55, 0.22, 0.34), (0.05, -0.5, 0.25, 0.2),
                                         (0.68, -0.55, 0.2, 0.36), (1.2, -0.5, 0.2, 0.24), (-1.2, 0.1, 0.17, 0.16),
                                         (-0.72, 0.15, 0.2, 0.15), (-0.2, 0.12, 0.17, 0.2), (0.32, 0.14, 0.2, 0.14),
                                         (0.82, 0.12, 0.18, 0.18), (1.25, 0.12, 0.15, 0.15))):
        with kit.at(x, 0.02 - z * 0.25, z, turn=kit.between(-50, 50)):
            basket(r, tall, tones[i % 4])
    for i in range(4):
        with kit.at(-1.0 + i * 0.66, 1.05, 0.42, turn=kit.between(-30, 30)):
            basket(0.15, 0.17, tones[(i + 1) % 4])
            kit.use("rope")
            kit.tube([(0, 0.3, 0), (0, 0.42, 0)], 0.006, 3)


def cloth(kit):
    """Bolts of cloth side by side, folded blankets, and two lengths that
    hang down."""
    tones = [(0.72, 0.42, 0.34), (0.88, 0.8, 0.64), (0.42, 0.5, 0.58), (0.58, 0.62, 0.48), (0.84, 0.62, 0.36),
             (0.9, 0.87, 0.8), (0.56, 0.38, 0.42)]
    for i in range(8):
        x = -1.24 + i * 0.355
        for k in range(2):
            with kit.at(x + 0.16 * k * (i < 7), 0.25 + 0.19 * k, -0.5, tilt=90):
                kit.use("canvas", tones[(i + 3 * k) % 7]).shade(0.08)
                kit.turned([(0.0, -0.36), (0.09, -0.36), (0.095, 0.0), (0.09, 0.36), (0.0, 0.36)], 9)
    for i in range(5):
        x = -1.14 + i * 0.57
        for k in range(3):
            kit.use("canvas", tones[(i * 2 + k) % 7]).shade(0.08)
            kit.box((x - 0.23, 0.02 + k * 0.06, 0.02), (x + 0.23, 0.075 + k * 0.06, 0.38), 0.02, 0)


def spices(kit):
    """Open sacks of spice and lentils, each in its colour, with a scoop."""
    tones = [(0.84, 0.5, 0.18), (0.7, 0.26, 0.16), (0.88, 0.74, 0.3), (0.5, 0.36, 0.24), (0.6, 0.62, 0.36),
             (0.86, 0.8, 0.66), (0.36, 0.28, 0.24), (0.8, 0.6, 0.42)]
    for i in range(8):
        x, z = -1.08 + (i % 4) * 0.72, 0.14 if i < 4 else -0.44
        with kit.at(x, 0.0 if i < 4 else 0.16, z):
            kit.use("canvas", (0.84, 0.74, 0.58)).shade(0.06)
            kit.turned([(0.2, 0.0), (0.27, 0.1), (0.25, 0.2), (0.28, 0.24), (0.25, 0.27), (0.22, 0.2)], 10)
            kit.use("plaster", tones[i]).shade(0.05)
            kit.turned([(0.23, 0.2), (0.12, 0.27), (0.0, 0.31)], 10)


def honey(kit):
    """Jars of honey and jam in rows, with lids of cloth."""
    tones = [(0.88, 0.56, 0.14), (0.62, 0.2, 0.16), (0.94, 0.72, 0.3), (0.42, 0.2, 0.26), (0.8, 0.42, 0.12)]
    for row in range(4):
        for i in range(12):
            x = -1.3 + i * 0.235
            with kit.at(x, 0.02 + row * 0.1, 0.3 - row * 0.3):
                kit.use("plain", tones[(i // 3 + row) % 5]).shade(0.06)
                kit.turned([(0.06, 0.0), (0.066, 0.11), (0.05, 0.14)], 7)
                kit.use("canvas", (0.9, 0.86, 0.76) if (i + row) % 2 else (0.72, 0.4, 0.32))
                kit.turned([(0.068, 0.125), (0.055, 0.155), (0.0, 0.16)], 7)
        if row:
            kit.use("plain", WOOD)
            kit.box((-1.42, 0.02 + row * 0.1 - 0.12, 0.3 - row * 0.3 - 0.14), (1.42, 0.02 + row * 0.1,
                    0.3 - row * 0.3 + 0.14),
                    0.0, 0)


def bucket(kit, x, y, z, tone, kind=0, size=1.0):
    """A bucket of zinc full of flowers of one kind."""
    with kit.at(x, y, z, turn=kit.between(0, 90), scale=size):
        kit.use("steel", (0.68, 0.72, 0.72)).shade(0.08)
        kit.turned([(0.0, 0.0), (0.1, 0.0), (0.14, 0.27), (0.125, 0.27), (0.11, 0.2), (0.0, 0.2)], 10)
        for i in range(6):
            a, r = i * 2.4, 0.14 * math.sqrt((i + 0.5) / 6)
            kit.use("moss", homes.LEAF).shade(0.2)
            with kit.at(math.sin(a) * r, 0.34 + kit.between(0.0, 0.06), math.cos(a) * r, turn=i * 37,
                        tilt=kit.between(-25, 25)):
                kit.turned([(0.0, -0.1), (0.075, 0.0), (0.0, 0.13)], 5)
        count = (11, 7, 15)[kind]
        for i in range(count):
            a, r = i * 2.4 + 0.5, 0.2 * math.sqrt((i + 0.5) / count)
            d = (0.055, 0.085, 0.04)[kind]
            kit.use("plain", tone).shade(0.12)
            with kit.at(math.sin(a) * r, 0.46 + 0.09 * (1 - r / 0.2) + kit.between(-0.02, 0.05), math.cos(a) * r,
                        turn=kit.between(0, 90), tilt=kit.between(-20, 32)):
                kit.turned([(d * 0.3, -d * 0.5), (d, d * 0.15), (0.0, d * 0.45)], 6)
                if kind == 1:
                    kit.use("plain", (0.42, 0.28, 0.16))
                    kit.turned([(d * 0.45, d * 0.36), (0.0, d * 0.56)], 6)


FLOWERS = [((0.9, 0.55, 0.62), 0), ((0.95, 0.78, 0.3), 1), ((0.95, 0.93, 0.88), 2), ((0.8, 0.3, 0.28), 0),
           ((0.6, 0.48, 0.76), 2), ((0.95, 0.66, 0.4), 0), ((0.94, 0.72, 0.76), 2), ((0.92, 0.84, 0.5), 0)]


SOLD = {"fruit": fruit, "greens": greens, "cheese": cheese, "bread": bread, "fish": fish, "pottery": pottery,
        "baskets": baskets, "cloth": cloth, "spices": spices, "honey": honey}
