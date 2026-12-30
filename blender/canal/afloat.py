# SPDX-License-Identifier: GPL-2.0-or-later
"""What floats on the canal: narrow boats, ducks and swans, reeds and water
lilies. Imported by together.py. As in the harbour, y is 0 at the water, and
nothing reaches far below it, because it is shown a second time as its
reflection."""
import math

import numpy as np

import boats
import cargo
import fronts
import spots as p

TAR = (0.14, 0.14, 0.15)
CREAM = (0.93, 0.89, 0.78)
BRASS = (0.86, 0.66, 0.32)


def _ring(kit, radius, thick, sides=11):
    """A flat ring around y."""
    kit.turned([(radius, 0.0), (radius + thick, 0.0), (radius + thick, 0.022), (radius, 0.022)], sides)


def _side(kit, x0, x1, base, high, paint, trim, windows, rounds):
    """What is on one side of a cabin, which lies in the plane z 0 and looks
    along z: windows aft, portholes fore, and painted panels between lines."""
    long = x1 - x0
    kit.use("plain", *trim)
    for y0, y1 in ((base + 0.05, base + 0.085), (high - 0.12, high - 0.085)):
        kit.box((x0 + 0.08, y0, 0.0), (x1 - 0.08, y1, 0.009), 0.0, 0)
    split = x0 + long * windows / (windows + rounds * 0.72)
    for x in (x0 + 0.08, split, x1 - 0.115):
        kit.box((x, base + 0.05, 0.0), (x + 0.035, high - 0.085, 0.009), 0.0, 1)
    for i in range(windows):
        x = x0 + 0.2 + (i + 0.5) * (split - x0 - 0.3) / windows
        w, low, top = 0.4, base + 0.27, high - 0.24
        boats.pane(kit, [(x - w, low, 0.004), (x + w, low, 0.004), (x + w, top, 0.004), (x - w, top, 0.004)],
                   0.012, frame=BRASS if trim[0] == CREAM else CREAM, bar=0.05)
        kit.use("canvas", (0.9, 0.86, 0.76))
        for s in (-1, 1):
            a, c = sorted((x + s * w, x + s * w * 0.62))
            kit.box((a, low, 0.012), (c, top, 0.014), 0.0, 1)
    for i in range(rounds):
        x = split + 0.15 + (i + 0.5) * (x1 - split - 0.3) / rounds
        with kit.at(x, (base + high) / 2, 0.0, tilt=90):
            kit.use("plain", BRASS)
            _ring(kit, 0.15, 0.045)
            kit.use("plain", (kit.between(0.15, 0.9),) * 3, "lit")
            kit.disc(0.152, 0.012, 11)


def _pots(kit, paint, by="own"):
    """A tub of flowers, painted like the boat."""
    kit.use("steel", paint, by)
    kit.turned([(0.13, 0.0), (0.17, 0.24), (0.15, 0.24), (0.14, 0.19), (0.0, 0.19)], 10)
    with kit.at(0.0, 0.04, 0.0):
        fronts.blooms(kit, 0.3, 9, None)


def _logs(kit):
    for level, count in enumerate((5, 4, 3)):
        for i in range(count):
            kit.use("bark", (0.95, 0.85, 0.75)).shade(0.2)
            z = (i - (count - 1) / 2) * 0.145
            y = 0.07 + level * 0.125
            kit.tube([(-0.24, y, z), (0.24, y, z)], 0.07, 7, caps=False)
            kit.use("timber", (0.86, 0.68, 0.48)).shade(0.1)
            for s in (-1, 1):
                with kit.at(s * 0.241, y, z, roll=-90 * s):
                    kit.disc(0.069, 0.0, 7)


def bicycle(kit, paint=(0.2, 0.24, 0.24), by="own", basket=True):
    """A bicycle that stands along x, its front wheel towards positive x."""
    r = 0.33
    for x in (-0.52, 0.54):
        ring = [(x + math.cos(a) * r, r + 0.02 + math.sin(a) * r, 0.0) for a in np.linspace(0, 2 * math.pi, 19)[:-1]]
        kit.use("rubber")
        kit.tube(ring, 0.019, 5, closed=True)
        kit.use("steel", (0.8, 0.8, 0.78))
        for k in range(5):
            a = k * math.pi / 5
            d = np.array((math.cos(a), math.sin(a), 0.0)) * (r - 0.02)
            c = np.array((x, r + 0.02, 0.0))
            kit.tube([c - d, c + d], 0.0045, 3, caps=False)
        kit.use("steel", paint, by)
        guard = [(x + math.cos(a) * (r + 0.045), r + 0.02 + math.sin(a) * (r + 0.045), 0.0)
                 for a in np.linspace(0.5, 2.9, 8)]
        kit.tube(guard, 0.017, 4)
    kit.use("steel", paint, by)
    crank, seat, head = (-0.06, 0.29, 0.0), (-0.2, 0.86, 0.0), (0.36, 0.84, 0.0)
    kit.tube([(-0.52, 0.35, 0.0), crank, (0.12, 0.42, 0.0), head], 0.017, 5)
    kit.tube([crank, seat], 0.016, 5)
    kit.tube([(-0.52, 0.35, 0.0), (-0.18, 0.76, 0.0), (0.12, 0.6, 0.0), (0.35, 0.78, 0.0)], 0.013, 5)
    kit.tube([(0.54, 0.35, 0.0), (0.42, 0.62, 0.0), (0.33, 1.02, 0.0)], 0.017, 5)
    kit.use("steel", (0.8, 0.8, 0.78))
    kit.tube([(0.14, 0.99, -0.27), (0.3, 1.04, -0.2), (0.34, 1.02, 0.0), (0.3, 1.04, 0.2), (0.14, 0.99, 0.27)], 0.012,
             5)
    kit.use("canvas", (0.45, 0.28, 0.18))
    kit.solid([(-0.36, 0.87, -0.09), (-0.36, 0.87, 0.09), (-0.07, 0.88, 0.02), (-0.07, 0.88, -0.02),
               (-0.36, 0.93, -0.09), (-0.36, 0.93, 0.09), (-0.07, 0.92, 0.02), (-0.07, 0.92, -0.02)],
              [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], 0.01)
    kit.use("iron")
    with kit.at(-0.06, 0.29, 0.03, tilt=90):
        kit.turned([(0.0, 0.0), (0.09, 0.0), (0.09, 0.012), (0.0, 0.012)], 12)
    kit.tube([(-0.3, 0.5, 0.0), (-0.34, 0.02, 0.16)], 0.01, 4)
    if basket:
        kit.use("netting", (0.72, 0.52, 0.34))
        with kit.at(0.52, 0.78, 0.0):
            kit.turned([(0.0, 0.0), (0.12, 0.0), (0.17, 0.24)], 8)
            kit.turned([(0.165, 0.24), (0.115, 0.01), (0.0, 0.01)], 8)


def narrow_boat(kit, length=14.0, paint=((1, 1, 1), "accent"), trim=(CREAM, "own"), roof=((0.62, 0.24, 0.2), "own"),
                windows=3, rounds=3, load=(), smoke=True):
    """A narrow boat: a long cabin on a low steel hull, somebody's home."""
    hull = boats.Hull(length, 2.12, stern=0.72, stern_part=0.06, bow_part=0.17, bow_power=1.7, low=0.62, fore=1.05,
                      aft=0.74, lowest=0.45, rake=0.35, tuck=0.05, count=17)
    kit.density = 8.0
    kit.use("steel", TAR)
    boats.skin(kit, hull, (-0.02, 0.3, 0.62))
    kit.use("steel", *paint)
    boats.skin(kit, hull, (0.62, 0.8, 1.0))
    kit.density = 0.0
    kit.use("steel", (0.2, 0.2, 0.21))
    boats.rail(kit, hull, 0.62, 0.03, out=0.01)
    kit.use("steel", (0.3, 0.3, 0.31))
    boats.rail(kit, hull, 1.0, 0.026)
    kit.use("steel", (0.4, 0.42, 0.42))
    boats.deck(kit, hull, 0.03, 0.02, 0.015, count=17)
    x0, x1 = -length / 2 + 1.75, length / 2 - 2.75
    base, top, half, tuck = 0.58, 1.62, 0.88, 0.1
    kit.density = 8.0
    kit.use("steel", *paint)
    boats.house(kit, x0, x1, half, base, top, 0.05, tuck, paint[0], windows=(0, 0, 0), by=paint[1], edge=0.02)
    kit.density = 6.0
    boats.roof(kit, x0 - 0.1, x1 + 0.06, half - tuck + 0.06, top - 0.02, *roof, thick=0.04)
    kit.density = 0.0
    lean = math.degrees(math.atan(tuck / (top - base)))
    for turn in (0, 180):
        a, c = (x0 + 0.1, x1 - 0.12) if turn == 0 else (-x1 + 0.12, -x0 - 0.1)
        with kit.at(turn=turn):
            with kit.at(0.0, base, half + 0.002, tilt=-lean):
                _side(kit, a, c, 0.02, top - base, paint, trim, windows, rounds)
        # Rails to hold on to along the roof.
        kit.use("steel", *trim)
        z = (half - tuck - 0.02) * (1 if turn == 0 else -1)
        kit.tube([(x0 + 0.2, top + 0.02, z), (x0 + 0.24, top + 0.1, z), (x1 - 0.24, top + 0.1, z),
                  (x1 - 0.2, top + 0.02, z)],
                 0.016, 5)
        for i in range(1, 6):
            x = x0 + (x1 - x0) * i / 6
            kit.tube([(x, top + 0.01, z), (x, top + 0.1, z)], 0.012, 4)
    # Aft: two doors that stand open, a hatch, the tiller.
    stern = -length / 2
    for s in (-1, 1):
        with kit.at(x0 - 0.02, base + 0.04, s * 0.33, turn=-90 + s * 105):
            kit.use("timber", (0.52, 0.2, 0.17))
            kit.box((0.0, 0.0, -0.015), (0.34, 0.92, 0.015), 0.0, 1)
            kit.use("plain", CREAM)
            for z in (-0.02, 0.015):
                kit.box((0.05, 0.1, z), (0.29, 0.42, z + 0.005), 0.0)
                kit.box((0.05, 0.5, z), (0.29, 0.84, z + 0.005), 0.0)
    kit.use("plain", (0.12, 0.1, 0.09))
    kit.box((x0 - 0.006, base + 0.04, -0.31), (x0 + 0.02, top - 0.1, 0.31), 0.0)
    kit.use("steel", *trim)
    kit.box((x0 + 0.1, top + 0.03, -0.36), (x0 + 1.05, top + 0.12, 0.36), 0.015, 0)
    path = [(stern + 0.28, 0.72, 0.0), (stern + 0.26, 1.15, 0.0), (stern + 0.42, 1.36, 0.0),
            (stern + 0.85, 1.42, 0.0),
            (stern + 1.35, 1.46, 0.05)]
    for i, (a, c) in enumerate(zip(path, path[1:])):
        kit.use("steel", (0.76, 0.2, 0.16) if i % 2 == 0 else CREAM)
        kit.tube([a, c], 0.026, 6)
    kit.use("plain", BRASS)
    kit.tube([path[-1], (stern + 1.62, 1.47, 0.06)], 0.02, 6)
    # Fore: a low well with a tent of canvas, a rope fender, a lamp.
    kit.use("canvas", (0.22, 0.25, 0.24))
    front = x1 + 1.35
    kit.solid([(x1, base, -0.8), (x1, base, 0.8), (x1, top - 0.02, 0.0), (front, base + 0.1, -0.62),
               (front, base + 0.1, 0.62), (front, top - 0.18, 0.0)],
              [[0, 1, 2], [5, 4, 3], [1, 0, 3, 4], [2, 1, 4, 5], [0, 2, 5, 3]], 0.02)
    kit.use("steel", (0.86, 0.85, 0.8))
    with kit.at(front + 0.25, 0.86, 0.0, roll=-90):
        kit.turned([(0.0, -0.1), (0.1, -0.08), (0.12, 0.05), (0.09, 0.05)], 10)
        kit.use("plain", (1, 0.95, 0.85), by="lamp")
        kit.disc(0.095, 0.045, 10)
    tip = np.array((length / 2, 0.8, 0.0))
    kit.rope([tip + (0.03 + 0.05 * math.sin(k), -0.35 + 0.05 * k, 0.0) for k in range(8)], 0.075, 7)
    # On the roof.
    if smoke:
        kit.use("iron")
        kit.tube([(x1 - 1.1, top, 0.42), (x1 - 1.1, top + 0.52, 0.42)], 0.062, 9)
        kit.use("plain", BRASS)
        for y in (0.14, 0.4):
            with kit.at(x1 - 1.1, top + y, 0.42):
                kit.turned([(0.064, 0.0), (0.07, 0.0), (0.07, 0.03), (0.064, 0.03)], 10)
        kit.use("iron")
        with kit.at(x1 - 1.1, top + 0.55, 0.42):
            kit.turned([(0.11, 0.03), (0.03, 0.1), (0.0, 0.1)], 9)
    for what, at in load:
        x = x0 + (x1 - x0) * at
        with kit.at(x, top + 0.035, 0.0):
            if what == "pots":
                for k, z in enumerate((0.3, -0.05, -0.38)):
                    with kit.at(k * 0.38, 0.0, z * 0.5 + 0.15):
                        _pots(kit, *(paint if k % 2 else trim))
            elif what == "logs":
                _logs(kit)
            elif what == "bicycle":
                with kit.at(0.0, 0.07, -0.1, tilt=80):
                    bicycle(kit, (0.68, 0.24, 0.2), basket=False)
            elif what == "pole":
                kit.use("timber", (0.8, 0.62, 0.42))
                kit.tube([(-2.2, 0.16, -0.22), (2.2, 0.16, -0.2)], 0.024, 6)
                kit.box((-1.6, 0.13, -0.5), (1.7, 0.17, -0.28), 0.008, 0)
                kit.use("iron")
                for s in (-1.2, 1.2):
                    kit.box((s - 0.02, 0.0, -0.52), (s + 0.02, 0.13, -0.15), 0.0)
            elif what == "box":
                kit.use("timber", (1, 1, 1), "accent")
                kit.box((-0.55, 0.0, -0.22), (0.55, 0.2, 0.22), 0.012, 0)
                with kit.at(0.0, 0.08, 0.0):
                    fronts.blooms(kit, 1.0, 16, None)
            elif what == "coil":
                cargo.coil(kit, 0.24, 2, 0.018, False)


def duck(kit, turn=0.0, drake=True, size=1.0):
    """A duck that swims towards positive x."""
    with kit.at(turn=turn, scale=size):
        body = (0.62, 0.6, 0.56) if drake else (0.5, 0.38, 0.27)
        for x, y, r, h, tone in ((0.0, 0.05, 0.1, 0.085, body), (-0.12, 0.07, 0.06, 0.05, (0.3, 0.26, 0.23))):
            kit.use("plain", tone)
            with kit.at(x, y, 0.0):
                kit.turned([(r * math.cos(a), h * math.sin(a)) for a in np.linspace(-0.6, math.pi / 2, 5)], 9,
                           squash=(1.75, 1.0))
        kit.use("plain", (0.42, 0.26, 0.18) if drake else body)
        kit.tube([(0.13, 0.07, 0), (0.17, 0.14, 0)], [0.05, 0.035], 7)
        kit.use("plain", (0.14, 0.36, 0.25) if drake else (0.44, 0.33, 0.23))
        with kit.at(0.19, 0.19, 0.0):
            kit.turned([(0.0, -0.05), (0.045, -0.01), (0.03, 0.035), (0.0, 0.045)], 8)
        kit.use("plain", (0.86, 0.62, 0.2))
        kit.box((0.22, 0.165, -0.018), (0.285, 0.18, 0.018), 0.0)


def swan(kit, turn=0.0):
    with kit.at(turn=turn):
        kit.use("plain", (0.95, 0.95, 0.93))
        with kit.at(0.0, 0.09, 0.0):
            kit.turned([(0.21 * math.cos(a), 0.2 * math.sin(a)) for a in np.linspace(-0.5, math.pi / 2, 6)], 12,
                       squash=(1.8, 1.0))
        for s in (-1, 1):
            with kit.at(-0.06, 0.17, s * 0.1, roll=14):
                kit.turned([(0.13 * math.cos(a), 0.15 * math.sin(a)) for a in np.linspace(-0.4, math.pi / 2, 5)], 9,
                           squash=(2.1, 0.7))
        kit.tube([(0.3, 0.14, 0), (0.42, 0.26, 0), (0.4, 0.42, 0), (0.37, 0.56, 0), (0.43, 0.66, 0), (0.5, 0.64, 0)],
                 [0.08, 0.055, 0.042, 0.038, 0.045, 0.03], 8)
        kit.use("plain", (0.88, 0.42, 0.16))
        kit.tube([(0.5, 0.64, 0), (0.59, 0.61, 0)], [0.026, 0.012], 6)
        kit.use("plain", (0.12, 0.12, 0.12))
        kit.block((0.505, 0.655, 0.0), (0.03, 0.025, 0.05), 0.0)


def reeds(kit, wide=1.4, count=46):
    """A clump of reeds that grows out of the water, seen from both sides."""
    for i in range(count):
        x, z = kit.between(-wide / 2, wide / 2), kit.between(-0.22, 0.22)
        high = kit.between(0.7, 1.45) * (1.0 - 0.35 * abs(2 * x / wide) ** 2)
        a = kit.between(0.0, 2 * math.pi)
        side = np.array((math.cos(a), 0.0, math.sin(a))) * 0.017
        out = np.array((-math.sin(a), 0.0, math.cos(a))) * high * kit.between(0.08, 0.34)
        foot, knee, tip = np.array((x, -0.03, z)), np.array((x, high * 0.62, z)) + out * 0.35, \
            np.array((x, high, z)) + out
        g = kit.between(0.8, 1.15)
        kit.use("plain", (0.42 * g, 0.5 * g, 0.24 * g) if i % 4 else (0.66 * g, 0.6 * g, 0.38 * g))
        points = [foot - side, foot + side, knee + side, knee - side, tip]
        kit.add(points, [[0, 1, 2, 3], [3, 2, 4]], [(0, 0)] * 7)
        kit.add(points, [[3, 2, 1, 0], [4, 2, 3]], [(0, 0)] * 7)
        if i % 7 == 0:
            kit.use("bark", (0.5, 0.34, 0.22))
            top = np.array((x, high * 1.05, z)) + out * 0.2
            kit.tube([(x, 0.0, z), tuple(top)], 0.006, 3, caps=False)
            kit.tube([tuple(top - (0, 0.16, 0)), tuple(top + (0, 0.04, 0))], 0.024, 6)


def lilies(kit, wide=2.4, deep=1.1, count=20):
    """Leaves of water lilies, some of them in flower."""
    for i in range(count):
        a = i * fronts.GOLD
        r = math.sqrt((i + 0.5) / count)
        with kit.at(math.sin(a) * r * wide / 2, 0.012 + 0.002 * (i % 4), math.cos(a) * r * deep / 2,
                    turn=kit.between(0, 360), tilt=kit.between(-2, 2)):
            size = kit.between(0.12, 0.2)
            kit.use("moss", (0.8, 1.0, 0.75)).shade(0.15)
            ring = [(math.sin(t) * size, 0.0, math.cos(t) * size) for t in np.linspace(0.25, 6.03, 10)]
            kit.add([(0.0, 0.0, 0.0), *ring], [[0, k, k + 1] for k in range(1, 10)],
                    [(0, 0), (0.1, 0), (0.1, 0.1)] * 9)
            if i % 5 == 1:
                kit.use("plain", (0.96, 0.86, 0.88))
                kit.turned([(0.0, 0.0), (0.05, 0.02), (0.075, 0.07), (0.035, 0.045), (0.0, 0.04)], 7)
                kit.use("plain", (0.94, 0.76, 0.24))
                kit.turned([(0.02, 0.045), (0.0, 0.07)], 6)
