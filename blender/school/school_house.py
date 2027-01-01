# SPDX-License-Identifier: GPL-2.0-or-later
"""The school, as they were built in the fifties: storeys of classrooms behind
ribbons of glass, stairs in a tower of glass, an entrance under a thin roof on
slim posts, and a gym. One looks into the rooms: chairs stand on the desks,
something is left on the blackboard. Imported by school_gathered.py."""
import math

import numpy as np

import buildings as b
import flat_homes as flats
import flat_shops as shops
import school_mosaic as mosaic
import school_plan as p

WHITE = (0.93, 0.92, 0.88)
PALE = (0.86, 0.87, 0.84)
STEEL = (0.42, 0.47, 0.48)
OAK = (0.68, 0.56, 0.42)
BOARD = (0.17, 0.27, 0.23)
## Papers, boxes and books.
TONES = [(0.86, 0.46, 0.36), (0.93, 0.76, 0.38), (0.44, 0.62, 0.72), (0.52, 0.68, 0.48), (0.94, 0.92, 0.86),
         (0.82, 0.6, 0.66), (0.62, 0.52, 0.72)]
## Curtains.
CLOTH = [(0.93, 0.89, 0.78), (0.8, 0.87, 0.85), (0.94, 0.83, 0.62), (0.9, 0.8, 0.74)]
flat, slab = flats.flat, flats.slab


# --- cut out of paper ------------------------------------------------------------------------

def paper(kit, what, x, y, s, z, tone):
    """Something children cut out and stuck on the glass, about 2 s across."""
    kit.use("plain", tone)
    at = lambda pts: shops._shape(kit, [(x + u * s, y + v * s) for u, v in pts], z)
    if what == "sun":
        shops._round(kit, x, y, 0.5 * s, z, 12)
        for i in range(8):
            a = i * math.pi / 4
            c, d = math.cos(a), math.sin(a)
            at([(c * 0.6 - d * 0.14, d * 0.6 + c * 0.14), (c * 0.6 + d * 0.14, d * 0.6 - c * 0.14), (c, d)])
    elif what == "star":
        turn = lambda i: (math.sin(i * math.pi / 5) * (1.0 if i % 2 == 0 else 0.42),
                          math.cos(i * math.pi / 5) * (1.0 if i % 2 == 0 else 0.42))
        for i in range(0, 10, 2):
            at([(0, 0), turn(i + 1), turn(i), turn(i - 1)])
    elif what == "fish":
        at([(-0.9, 0.0), (-0.4, -0.42), (0.3, -0.3), (0.55, 0.0), (0.3, 0.3), (-0.4, 0.42)])
        at([(0.45, 0.0), (1.0, -0.4), (1.0, 0.4)])
    elif what == "flower":
        for i in range(5):
            a = i * 2 * math.pi / 5 + 0.3
            shops._round(kit, x + math.cos(a) * 0.55 * s, y + math.sin(a) * 0.55 * s, 0.38 * s, z, 8)
        kit.use("plain", (0.95, 0.83, 0.42))
        shops._round(kit, x, y, 0.32 * s, z + 0.004, 8)
    elif what == "bird":
        at([(-0.95, 0.3), (-0.3, -0.25), (0.35, -0.3), (0.95, 0.25), (0.3, 0.14), (-0.2, 0.2)])
        at([(-0.25, 0.1), (0.25, 0.1), (0.3, 0.8)])
    elif what == "house":
        at([(-0.6, -0.8), (0.6, -0.8), (0.6, 0.15), (-0.6, 0.15)])
        at([(-0.8, 0.15), (0.8, 0.15), (0.0, 0.85)])
    else:
        # A butterfly.
        for sx in (-1, 1):
            shops._round(kit, x + sx * 0.45 * s, y + 0.3 * s, 0.42 * s, z, 9)
            shops._round(kit, x + sx * 0.36 * s, y - 0.34 * s, 0.32 * s, z, 8)


PAPERS = ["sun", "fish", "star", "flower", "bird", "house", "butterfly"]


# --- rooms ---------------------------------------------------------------------------------------

def desk(kit, x, y, z, turn=0.0, up=True):
    """A desk for two with its chairs put up on it, or beside it."""
    with kit.at(x, y, z, turn=turn):
        kit.use("plain", (0.78, 0.66, 0.48))
        kit.box((-0.62, 0.68, -0.27), (0.62, 0.72, 0.27), 0.0, 0)
        kit.use("steel", STEEL)
        for px in (-0.56, 0.56):
            kit.box((px - 0.02, 0.0, -0.22), (px + 0.02, 0.68, -0.18), 0.0, 1)
            kit.box((px - 0.02, 0.0, 0.18), (px + 0.02, 0.68, 0.22), 0.0, 1)
        for k, px in enumerate((-0.3, 0.3)):
            tone = ((1, 1, 1), "accent") if (k + round(x * 2)) % 3 else ((0.44, 0.56, 0.62), "own")
            base = 1.14 if up else 0.0
            with kit.at(px, base, 0.0 if up else 0.5, tilt=180 if up else 0):
                # Upside down its seat lies on the desk.
                kit.use("plain", *tone)
                kit.box((-0.18, 0.4, -0.18), (0.18, 0.43, 0.18), 0.0, 0)
                kit.box((-0.18, 0.62 if not up else -0.1, 0.15), (0.18, 0.8 if not up else 0.1, 0.18), 0.0, 0)
                kit.use("steel", STEEL)
                for sx in (-0.16, 0.16):
                    kit.box((sx - 0.012, 0.0, -0.16), (sx + 0.012, 0.4, -0.136), 0.0, 1)
                    kit.box((sx - 0.012, 0.0, 0.14), (sx + 0.012, 0.4, 0.164), 0.0, 1)


def blackboard(kit, x, y, z, what, wide=3.0):
    """A board with a shelf, on which somebody has drawn."""
    kit.use("timber", OAK)
    kit.box((x - wide / 2 - 0.05, y - 0.05, z), (x + wide / 2 + 0.05, y + 1.25, z + 0.03), 0.0, 0)
    kit.use("plain", BOARD)
    flat(kit, x - wide / 2, y, x + wide / 2, y + 1.2, z + 0.034)
    kit.use("timber", OAK)
    kit.box((x - wide / 2, y - 0.08, z), (x + wide / 2, y - 0.04, z + 0.12), 0.0, 0)
    chalk = (0.92, 0.93, 0.9)
    line = lambda a, c, w=0.03: shops._bone(kit, (x + a[0], y + a[1]), (x + c[0], y + c[1]), w, z + 0.04)
    kit.use("plain", chalk)
    if what == "sums":
        for i, (one, two, three) in enumerate((("3", "4", "7"), ("5", "2", "7"), ("6", "3", "9"))):
            top = y + 0.84 - i * 0.34
            for k, sign in enumerate((one, "+", two, "=", three)):
                figure(kit, sign, x - 1.2 + k * 0.24, top, 0.2, z + 0.04, 0.03)
        kit.use("plain", (0.95, 0.83, 0.45))
        paper(kit, "sun", x + 0.75, y + 0.62, 0.34, z + 0.04, (0.95, 0.83, 0.45))
    elif what == "drawing":
        for a, c in (((-1.1, 0.15), (-1.1, 0.6)), ((-1.1, 0.6), (-0.75, 0.92)), ((-0.75, 0.92), (-0.4, 0.6)),
                     ((-0.4, 0.6), (-0.4, 0.15)), ((-0.4, 0.15), (-1.1, 0.15)), ((-0.84, 0.15), (-0.84, 0.42)),
                     ((-0.66, 0.42), (-0.66, 0.15)), ((-0.84, 0.42), (-0.66, 0.42)), ((0.0, 0.15), (1.2, 0.15))):
            line(a, c)
        kit.use("plain", (0.6, 0.82, 0.62))
        for i in range(5):
            line((0.1 + i * 0.25, 0.16), (0.1 + i * 0.25, 0.42))
        for i in range(5):
            paper(kit, "flower", x + 0.1 + i * 0.25, y + 0.5, 0.1, z + 0.04, TONES[i % 3])
    else:
        # Waves and letters that are none: somebody practises to write.
        for row in range(3):
            for i in range(9):
                u = -1.25 + i * 0.18
                line((u, 0.86 - row * 0.32), (u + 0.09, 1.0 - row * 0.32), 0.022)
                line((u + 0.09, 1.0 - row * 0.32), (u + 0.18, 0.86 - row * 0.32), 0.022)
        kit.use("plain", (0.93, 0.7, 0.62))
        paper(kit, "star", x + 0.95, y + 0.6, 0.28, z + 0.04, (0.93, 0.7, 0.62))


## The strokes of figures in a box of 0.6 by 1.
FIGURES = {
    "1": [((0.1, 0.7), (0.35, 1.0)), ((0.35, 1.0), (0.35, 0.0))],
    "2": [((0.0, 0.85), (0.3, 1.0)), ((0.3, 1.0), (0.6, 0.75)), ((0.6, 0.75), (0.0, 0.0)), ((0.0, 0.0), (0.6, 0.0))],
    "3": [((0.0, 1.0), (0.6, 1.0)), ((0.6, 1.0), (0.25, 0.58)), ((0.25, 0.58), (0.6, 0.3)), ((0.6, 0.3), (0.3, 0.0)),
          ((0.3, 0.0), (0.0, 0.12))],
    "4": [((0.4, 1.0), (0.0, 0.35)), ((0.0, 0.35), (0.6, 0.35)), ((0.42, 0.6), (0.42, 0.0))],
    "5": [((0.55, 1.0), (0.05, 1.0)), ((0.05, 1.0), (0.05, 0.56)), ((0.05, 0.56), (0.55, 0.5)),
          ((0.55, 0.5), (0.5, 0.06)), ((0.5, 0.06), (0.0, 0.0))],
    "6": [((0.5, 1.0), (0.02, 0.45)), ((0.02, 0.45), (0.06, 0.05)), ((0.06, 0.05), (0.52, 0.02)),
          ((0.52, 0.02), (0.58, 0.42)), ((0.58, 0.42), (0.04, 0.48))],
    "7": [((0.0, 1.0), (0.6, 1.0)), ((0.6, 1.0), (0.2, 0.0))],
    "8": [((0.3, 0.54), (0.04, 0.8)), ((0.04, 0.8), (0.3, 1.0)), ((0.3, 1.0), (0.56, 0.8)), ((0.56, 0.8), (0.3, 0.54)),
          ((0.3, 0.54), (0.0, 0.25)), ((0.0, 0.25), (0.3, 0.0)), ((0.3, 0.0), (0.6, 0.25)), ((0.6, 0.25), (0.3, 0.54))],
    "9": [((0.55, 0.52), (0.08, 0.56)), ((0.08, 0.56), (0.05, 0.94)), ((0.05, 0.94), (0.52, 0.98)),
          ((0.52, 0.98), (0.56, 0.5)), ((0.56, 0.5), (0.2, 0.0))],
    "+": [((0.05, 0.5), (0.55, 0.5)), ((0.3, 0.25), (0.3, 0.75))], "=": [((0.05, 0.62), (0.55, 0.62)),
                                                                     ((0.05, 0.36), (0.55, 0.36))]}


def figure(kit, sign, x, y, size, z, thick=0.03):
    for a, c in FIGURES[sign]:
        shops._bone(kit, (x + a[0] * size, y + a[1] * size), (x + c[0] * size, y + c[1] * size), thick, z)


def world(kit, x, y, z):
    """A map of an island nobody has been to."""
    kit.use("plain", (0.6, 0.76, 0.8))
    flat(kit, x - 0.95, y, x + 0.95, y + 1.25, z)
    for tone, pts in (((0.74, 0.78, 0.5), [(-0.7, 0.35), (-0.3, 0.2), (0.1, 0.4), (0.0, 0.85), (-0.45, 1.05),
                                           (-0.75, 0.75)]),
                      ((0.88, 0.76, 0.5), [(0.3, 0.55), (0.7, 0.5), (0.75, 0.95), (0.45, 1.08)]),
                      ((0.82, 0.6, 0.46), [(0.35, 0.12), (0.62, 0.15), (0.55, 0.36)])):
        kit.use("plain", tone)
        shops._shape(kit, [(x + u, y + v) for u, v in pts], z + 0.006)


def room(kit, x0, x1, y, rng, what, deep=3.5, up=True, late=False):
    """What one sees of a classroom through its windows: walls, ceiling, a
    board, pictures, shelves, lamps and desks. `late`: its lamps burn at night."""
    high = p.STOREY - 0.42
    a, c, back = x0 + 0.12, x1 - 0.12, -deep
    wall = [(1.0, 0.97, 0.86), (0.9, 0.98, 0.93), (1.0, 0.94, 0.8), (0.93, 0.97, 1.0)][int(rng.integers(4))]
    with kit.light(3.0):
        kit.use("plaster", wall)
        kit.surface([[(a, y, back), (c, y, back)], [(a, y + high, back), (c, y + high, back)]])
        kit.surface([[(a, y, -0.2), (a, y, back)], [(a, y + high, -0.2), (a, y + high, back)]])
        kit.surface([[(c, y, back), (c, y, -0.2)], [(c, y + high, back), (c, y + high, -0.2)]])
        kit.use("plain", (0.94, 0.94, 0.91))
        kit.surface([[(a, y + high, back), (c, y + high, back)], [(a, y + high, -0.2), (c, y + high, -0.2)]])
        kit.use("timber", (0.95, 0.8, 0.6))
        kit.surface([[(a, y, -0.2), (c, y, -0.2)], [(a, y, back), (c, y, back)]])
    wide = c - a
    z = back + 0.02
    with kit.light(0.0):
        # A strip of hooks and pictures over shelves, and the board.
        blackboard(kit, a + 2.05, y + 1.0, z, ["sums", "drawing", "waves"][int(rng.integers(3))]
                   if what != "art" else "drawing")
        if what in ("desks", "science"):
            world(kit, c - 1.5, y + 1.05, z + 0.01)
        else:
            for i in range(10):
                px, py = c - 2.3 + (i % 5) * 0.46, y + 1.2 + (i // 5) * 0.52
                kit.use("plain", TONES[int(rng.integers(len(TONES)))])
                flat(kit, px - 0.18, py - 0.2, px + 0.18, py + 0.2, z + 0.01)
                paper(kit, PAPERS[int(rng.integers(len(PAPERS)))], px, py, 0.12, z + 0.016,
                      TONES[int(rng.integers(len(TONES)))])
        kit.use("timber", OAK)
        kit.box((c - 2.5, y + 0.02, z), (c - 0.3, y + 0.8, z + 0.34), 0.0, 0)
        for i in range(8):
            kit.use("plain", TONES[int(rng.integers(len(TONES)))])
            px = c - 2.4 + i * 0.27
            kit.box((px, y + 0.8, z + 0.05), (px + 0.2, y + 0.8 + float(rng.uniform(0.14, 0.3)), z + 0.28), 0.0, 1)
        # Lamps like moons.
        for px in (a + wide * 0.25, a + wide * 0.75):
            for pz in (-1.1, -2.5):
                kit.use("plain", (0.3, 0.32, 0.32))
                kit.tube([(px, y + high, pz), (px, y + high - 0.42, pz)], 0.012, 3, caps=False)
                kit.use("plain", (1.0, 0.95, 0.85), by="lamp" if late else "own")
                with kit.at(px, y + high - 0.58, pz):
                    kit.turned([(0.0, -0.17), (0.14, -0.09), (0.17, 0.02), (0.1, 0.14), (0.03, 0.17)], 8)
        if what == "art":
            # Easels, and birds of paper on strings.
            for i in range(3):
                px = a + 1.2 + i * wide * 0.28
                kit.use("timber", OAK)
                for s in (-0.3, 0.3):
                    kit.beam((px + s, y, -1.1), (px + s * 0.4, y + 1.6, -1.35), 0.035, 0.035, 0.0)
                kit.use("plain", (0.95, 0.94, 0.9))
                with kit.at(px, y + 0.75, -1.16, tilt=-9):
                    flat(kit, -0.36, 0.0, 0.36, 0.72, 0.0)
                    paper(kit, PAPERS[(i * 3 + 1) % 7], 0.0, 0.36, 0.24, 0.005, TONES[(i * 2) % 7])
            for i in range(7):
                px, drop = a + 0.6 + i * (wide - 1.2) / 6, float(rng.uniform(0.35, 0.8))
                kit.use("plain", (0.9, 0.9, 0.88))
                kit.tube([(px, y + high, -0.9), (px, y + high - drop, -0.9)], 0.004, 3, caps=False)
                paper(kit, "bird", px, y + high - drop - 0.1, 0.19, -0.9, TONES[i % 7])
        else:
            for i in range(4):
                for j in range(2):
                    desk(kit, a + 0.95 + i * (wide - 1.9) / 3, y, -0.95 - j * 1.2, up=up)
        if what == "science":
            # A skeleton it is not: a globe, and a ball for every planet.
            for i, (r, tone) in enumerate(((0.2, (0.95, 0.76, 0.35)), (0.07, (0.7, 0.62, 0.54)),
                                           (0.1, (0.85, 0.7, 0.5)),
                                           (0.11, (0.4, 0.6, 0.72)), (0.08, (0.8, 0.45, 0.34)),
                                           (0.16, (0.86, 0.72, 0.58)))):
                px = a + 1.0 + i * 0.62
                kit.use("plain", (0.9, 0.9, 0.88))
                kit.tube([(px, y + high, -0.75), (px, y + high - 0.6, -0.75)], 0.004, 3, caps=False)
                kit.use("plain", tone)
                with kit.at(px, y + high - 0.6, -0.75):
                    kit.turned([(0.0, -r), (r * 0.8, -r * 0.55), (r, 0.0), (r * 0.8, r * 0.55), (0.0, r)], 9)


# --- the front ------------------------------------------------------------------------------------

def storey(kit, x0, x1, y, bays, rng, rooms=(), density=8.0, level=2, accent=0, late=()):
    """A storey of ribbon windows at z 0: panels, glass and slim frames between
    thin piers. `rooms` are open behind their glass: (first bay, bays, what);
    the bays in `late` are lit at night."""
    wide = (x1 - x0) / bays
    low, sill, light, head = y + 0.08, y + 0.92, y + 2.34, y + 2.92
    holes = [(x0 + i * wide + 0.13, low, x0 + (i + 1) * wide - 0.13, head) for i in range(bays)]
    with kit.light(density):
        b.wall(kit, x0, x1, y, y + p.STOREY, holes, layer="plaster", by="wall", deep=0.22)
    opened = {i for first, count, _ in rooms for i in range(first, first + count)}
    with kit.light(0.0):
        for i, (a, _, c, _) in enumerate(holes):
            third = (c - a) / 3
            kit.asleep = 0.0 if i in late else 1.0
            for k in range(3):
                u, v = a + k * third, a + (k + 1) * third
                # A panel in the paint of the ground, its neighbours pale.
                coloured = (i * 3 + k + accent) % 4 in (0, 1)
                kit.use("plain", (1, 1, 1) if coloured else PALE, "accent" if coloured else "own")
                slab(kit, u + 0.02, low + 0.03, -0.18, v - 0.02, sill - 0.05, -0.1, ends=False)
                b.pane(kit, u, light, v, head, -0.15)
                if i not in opened:
                    b.pane(kit, u, sill, v, light, -0.15)
            kit.use("plain", WHITE)
            for k in range(4):
                u = a + k * third
                slab(kit, u - 0.03 + (0.03 if k == 0 else 0) - (0.03 if k == 3 else 0), low, -0.16,
                     u + 0.03 + (0.03 if k == 0 else 0) - (0.03 if k == 3 else 0), head, -0.06)
            for h, t in ((low, 0.03), (sill - 0.05, 0.07), (light - 0.03, 0.06), (head - 0.05, 0.05)):
                slab(kit, a, h, -0.16, c, h + t, -0.07, ends=False)
            kit.use("concrete", b.STONE)
            slab(kit, a - 0.02, sill - 0.01, -0.07, c + 0.02, sill + 0.03, 0.05)
            if level < 2:
                continue
            # What hangs on the glass and stands on the sill.
            for k in range(3):
                m = a + (k + 0.5) * third
                if rng.random() < 0.36:
                    paper(kit, PAPERS[int(rng.integers(len(PAPERS)))], m + float(rng.uniform(-0.12, 0.12)),
                          sill + float(rng.uniform(0.45, 1.05)), float(rng.uniform(0.16, 0.25)), -0.08,
                          TONES[int(rng.integers(len(TONES)))])
                elif rng.random() < 0.35:
                    _sill_plant(kit, m, sill + 0.03, rng)
            if rng.random() < 0.4:
                kit.use("canvas", CLOTH[int(rng.integers(len(CLOTH)))], size=0.5)
                s = a + 0.05 if rng.random() < 0.5 else c - 0.45
                flat(kit, s, sill + 0.05, s + 0.4, light - 0.04, -0.17)


def _sill_plant(kit, x, y, rng):
    kit.use("plain", TONES[int(rng.integers(len(TONES)))])
    kit.box((x - 0.08, y, -0.3), (x + 0.08, y + 0.14, -0.16), 0.0, 1)
    kit.use("moss", (0.7, 0.95, 0.62)).shade(0.15)
    for i in range(5):
        a = i * 1.257
        q = [(x, y + 0.12, -0.23), (x + math.cos(a) * 0.1 + 0.03, y + 0.26, -0.23 + math.sin(a) * 0.06),
             (x + math.cos(a) * 0.19, y + 0.24 + 0.1 * (i % 2), -0.23 + math.sin(a) * 0.1),
             (x + math.cos(a) * 0.1 - 0.03, y + 0.3, -0.23 + math.sin(a) * 0.06)]
        kit.add(q, [[0, 1, 2, 3]], [(0, 0), (0.1, 0.1), (0, 0.2), (-0.1, 0.1)])
        kit.add(q, [[3, 2, 1, 0]], [(-0.1, 0.1), (0, 0.2), (0.1, 0.1), (0, 0)])


def stairs(walls, kit):
    """The tower of glass with the stairs behind it, its foot the entrance."""
    x0, x1 = p.STAIRS
    top, out = p.TOP + 0.9, 0.7
    kit.asleep = 0.08
    for x, turn in ((x0, -90), (x1, 90)):
        with b.both(walls, kit, x, 0.0, out / 2, turn=turn), walls.light(7.0):
            b.wall(walls, -out / 2, out / 2, 0.0, top, paint=b.BRICK[2])
    with kit.at(0.0, 0.0, out), kit.light(0.0):
        with walls.at(0.0, 0.0, out), walls.light(7.0):
            for a, c in ((x0, x0 + 0.34), (x1 - 0.34, x1)):
                b.wall(walls, a, c, 0.0, top, paint=b.BRICK[2])
        a, c = x0 + 0.34, x1 - 0.34
        low = 3.3
        rows, columns = 8, 4
        w, h = (c - a) / columns, (top - 0.35 - low) / rows
        for i in range(rows):
            for k in range(columns):
                u, v = a + k * w, low + i * h
                tinted = (i * 3 + k * 5) % 11 == 2
                if tinted:
                    kit.use("plain", (1, 1, 1), "accent")
                    flat(kit, u, v, u + w, v + h, -0.1)
                else:
                    b.pane(kit, u, v, u + w, v + h, -0.1)
        # The flights behind the glass, seen as pale bands.
        kit.use("concrete", (0.8, 0.79, 0.74))
        for i in range(4):
            y = low - 0.2 + i * p.STOREY / 2
            s = 1 if i % 2 else -1
            p0, p1 = (a, c) if s > 0 else (c, a)
            q = [(p0, y), (p1, y + p.STOREY / 2), (p1, y + p.STOREY / 2 + 0.28), (p0, y + 0.28)]
            if y + p.STOREY / 2 + 0.28 < top - 0.3:
                shops._shape(kit, q if s > 0 else q[::-1], -0.09)
        kit.use("plain", WHITE)
        for k in range(columns + 1):
            u = a + k * w
            slab(kit, u - 0.03, low, -0.1, u + 0.03, top - 0.35, 0.0)
        for i in range(rows + 1):
            slab(kit, a, low + i * h - 0.03, -0.1, c, low + i * h + 0.03, -0.01, ends=False)
        kit.use("plaster", (1, 1, 1), "wall")
        kit.box((x0 - 0.1, top - 0.35, -out - 0.3), (x1 + 0.1, top, 0.12), 0.0, 0)
        # Three doors of glass, an open one among them, and a light above.
        kit.use("plain", (0.94, 0.9, 0.8))
        flat(kit, a, p.FOOT, c, low, -2.2)
        for i in range(3):
            d = a + (c - a) * i / 3
            e = a + (c - a) * (i + 1) / 3
            kit.use("timber", (0.62, 0.46, 0.32))
            for q0, q1 in ((d, d + 0.09), (e - 0.09, e)):
                slab(kit, q0, p.FOOT, -0.1, q1, 2.75, 0.0)
            slab(kit, d, 2.66, -0.1, e, 2.78, 0.0, ends=False)
            slab(kit, d + 0.09, p.FOOT, -0.1, e - 0.09, p.FOOT + 0.3, -0.03, ends=False)
            b.pane(kit, d, 2.78, e, low, -0.08)
            if i != 1:
                b.pane(kit, d + 0.09, p.FOOT + 0.3, e - 0.09, 2.66, -0.07)
                kit.use("plain", (0.88, 0.74, 0.42))
                slab(kit, d + 0.12 if i else e - 0.2, 1.35, -0.07, d + 0.2 if i else e - 0.12, 1.65, 0.0)
        kit.use("plain", (0.95, 0.94, 0.9))
        flat(kit, a + 0.35, 1.6, a + 0.65, 2.0, -0.062)
        # Steps, a ramp for wheels at their side, and a roof as thin as a wing.
        kit.use("concrete", (0.78, 0.76, 0.7))
        for i in range(3):
            kit.box((x0 - 0.9, -0.05, -0.1), (x1 + 0.9, p.FOOT - i * 0.15, 1.5 + i * 0.36), 0.0, 0)
        kit.solid([(x1 + 0.9, -0.05, 0.1), (x1 + 5.2, -0.05, 0.1), (x1 + 5.2, -0.05, 1.3), (x1 + 0.9, -0.05, 1.3),
                   (x1 + 0.9, p.FOOT, 0.1), (x1 + 5.2, -0.02, 0.1), (x1 + 5.2, -0.02, 1.3), (x1 + 0.9, p.FOOT, 1.3)],
                  [[3, 2, 1, 0], [4, 7, 6, 5], [3, 7, 4, 0], [2, 6, 7, 3], [1, 5, 6, 2], [0, 4, 5, 1]], 0.0)
        kit.use("steel", (1, 1, 1), "accent")
        for z in (0.16, 1.26):
            kit.tube([(x1 + 0.9, 1.35, z), (x1 + 5.1, 0.9, z)], 0.022, 5)
            for t in (0.02, 0.35, 0.68, 0.99):
                x = x1 + 0.9 + 4.2 * t
                kit.box((x - 0.018, p.FOOT * (1 - t) - 0.05, z - 0.018), (x + 0.018, 1.35 - 0.45 * t, z + 0.018), 0.0,
                        1)
    with kit.light(8.0):
        x, half, z0, z1 = (x0 + x1) / 2, 3.9, 0.0, 4.5
        kit.use("plaster", (1, 1, 1), "wall")
        kit.solid([(x - half, 2.98, z0), (x + half, 2.98, z0), (x + half, 3.3, z1), (x - half, 3.3, z1),
                   (x - half, 3.16, z0), (x + half, 3.16, z0), (x + half, 3.42, z1), (x - half, 3.42, z1)],
                  [[3, 0, 1, 2], [4, 7, 6, 5], [3, 2, 6, 7], [2, 1, 5, 6], [0, 3, 7, 4], [1, 0, 4, 5]], 0.0)
    with kit.light(0.0):
        kit.use("plain", (1, 1, 1), "accent")
        slab(kit, x - half - 0.02, 3.24, z1 - 0.1, x + half + 0.02, 3.46, z1 + 0.03)
        kit.use("steel", (0.9, 0.9, 0.87))
        for s in (-1, 1):
            # Posts like a V.
            for lean in (-0.85, 0.45):
                kit.tube([(x + s * 2.7, 0.0, z1 - 0.9), (x + s * 2.7 + lean * s, 3.28, z1 - 0.5)], 0.045, 7)
        for px in (-2.0, 0.0, 2.0):
            with kit.at(x + px, 3.14, 2.4):
                kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
                kit.turned([(0.0, -0.1), (0.13, -0.05), (0.14, 0.02)], 10)


def pier(walls, kit):
    """The pier of brick beside the stairs with the clock and the bell."""
    x0, x1 = p.PIER
    m = (x0 + x1) / 2
    with walls.light(8.0):
        b.wall(walls, x0, x1, 0.0, p.TOP, z=0.12, paint=b.BRICK[2])
        with walls.at(x1, 0.0, 0.06, turn=90):
            b.wall(walls, -0.06, 0.06, 0.0, p.TOP, paint=b.BRICK[2])
    with kit.at(m, 6.35, 0.13):
        dial(kit, 0.78)
    with kit.at(m, 4.75, 0.13):
        # The bell of the school: a gong under a small roof.
        kit.use("plain", WHITE)
        kit.box((-0.17, -0.19, 0.0), (0.17, 0.19, 0.07), 0.0, 1)
        kit.use("steel", (0.85, 0.72, 0.42))
        with kit.at(0.0, 0.0, 0.07, tilt=90):
            kit.turned([(0.17, 0.0), (0.16, 0.05), (0.1, 0.1), (0.0, 0.12)], 12)
        kit.use("steel", STEEL)
        kit.box((-0.25, 0.24, 0.0), (0.25, 0.27, 0.26), 0.0, 0)
    # A glass case with notices.
    with kit.at(m, 1.35, 0.13):
        kit.use("timber", OAK)
        kit.box((-0.62, 0.0, 0.0), (0.62, 0.95, 0.07), 0.0, 0)
        kit.use("plain", (0.5, 0.62, 0.54))
        flat(kit, -0.56, 0.06, 0.56, 0.89, 0.075)
        for i in range(5):
            kit.use("plain", TONES[(i * 3 + 4) % 7])
            px, py = -0.4 + (i % 3) * 0.38, 0.14 + (i // 3) * 0.4
            flat(kit, px - 0.13, py, px + 0.13, py + 0.32, 0.08)


def dial(kit, r):
    """A clock without figures, its rim a ring of light."""
    with kit.at(tilt=90):
        kit.use("steel", STEEL)
        kit.turned([(r + 0.07, 0.0), (r + 0.07, 0.1), (r, 0.12)], 26)
    kit.use("plain", (1.0, 0.97, 0.9), by="lamp")
    shops._round(kit, 0.0, 0.0, r + 0.02, 0.1, 26, r - 0.05)
    kit.use("plain", (0.97, 0.96, 0.92))
    shops._round(kit, 0.0, 0.0, r - 0.05, 0.102, 26)
    kit.use("plain", (0.14, 0.15, 0.17))
    for i in range(12):
        a = i * math.pi / 6
        long = 0.2 if i % 3 == 0 else 0.1
        shops._bone(kit, (math.sin(a) * (r - 0.1 - long), math.cos(a) * (r - 0.1 - long)),
                    (math.sin(a) * (r - 0.1), math.cos(a) * (r - 0.1)), 0.07 if i % 3 == 0 else 0.035, 0.106)
    for a, long, w in ((math.radians(305), 0.5, 0.075), (math.radians(60), 0.76, 0.05)):
        shops._bone(kit, (-math.sin(a) * 0.1, -math.cos(a) * 0.1), (math.sin(a) * long * r, math.cos(a) * long * r), w,
                    0.112)
    kit.use("plain", (1, 1, 1), "accent")
    shops._round(kit, 0.0, 0.0, 0.065, 0.118, 9)


def deck(walls, kit, x0, x1, top, front, back, rng, things=3):
    """A flat roof of pebbles behind a low edge, with skylights like bubbles."""
    with walls.light(3.0):
        walls.use("ballast", (0.95, 0.94, 0.9))
        walls.surface([[(x0, top - 0.2, front), (x1, top - 0.2, front)],
                       [(x0, top - 0.2, back), (x1, top - 0.2, back)]])
    with kit.light(0.0):
        kit.use("plaster", (1, 1, 1), "wall")
        for a, e, c, d in ((x0, back, x1, back + 0.25), (x0, back, x0 + 0.25, front), (x1 - 0.25, back, x1, front)):
            kit.box((a, top - 0.4, e), (c, top + 0.1, d), 0.0)
        kit.use("steel", (0.55, 0.6, 0.6))
        for a, e, c, d in ((x0 - 0.05, front - 0.3, x1 + 0.05, front + 0.14),
                           (x0 - 0.05, back - 0.05, x1 + 0.05, back + 0.3),
                           (x0 - 0.05, back, x0 + 0.3, front), (x1 - 0.3, back, x1 + 0.05, front)):
            kit.box((a, top + 0.1, e), (c, top + 0.16, d), 0.0)
        for i in range(things):
            x = x0 + (x1 - x0) * (i + 0.5) / things
            z = front + (back - front) * float(rng.uniform(0.35, 0.65))
            kit.use("plaster", (0.9, 0.9, 0.87))
            kit.box((x - 0.6, top - 0.2, z - 0.6), (x + 0.6, top + 0.08, z + 0.6), 0.0, 0)
            kit.use("plain", (0.78, 0.85, 0.86))
            with kit.at(x, top + 0.08, z, turn=45):
                kit.turned([(0.76, 0.0), (0.6, 0.2), (0.3, 0.31), (0.0, 0.34)], 4)


## Lamps on the piers between the windows: their x.
WALL_LAMPS = (-13.85, -10.75, -7.5, -4.25, 8.8, 12.05)


def school(walls, kit):
    """The whole building, its front at z 0 of its own axes: call it with the
    kits moved to p.FRONT."""
    usual = kit.asleep
    rng = np.random.default_rng(11)
    f, s = p.FOOT, p.STOREY
    for x0, x1, top in ((*p.WING, p.WING_TOP), (*p.HIGH, p.TOP)):
        # The plinth.
        with kit.light(6.0):
            kit.use("concrete", (0.7, 0.68, 0.63))
            kit.surface([[(x0, 0.0, 0.04), (x1, 0.0, 0.04)], [(x0, f, 0.04), (x1, f, 0.04)],
                         [(x0, f + 0.001, 0.0), (x1, f + 0.001, 0.0)]])
        with kit.light(8.0):
            kit.use("plaster", (1, 1, 1), "wall")
            kit.surface([[(x0, top - 0.3, 0.0), (x1, top - 0.3, 0.0)], [(x0, top + 0.1, 0.0), (x1, top + 0.1, 0.0)]])
    storey(kit, *p.WING, f, 4, rng, [(0, 2, "desks"), (2, 2, "science")], accent=0, late=(2, 3))
    storey(kit, *p.WING, f + s, 4, rng, [(0, 2, "art"), (2, 2, "desks")], accent=2, late=(0, 1))
    for i, (y, what) in enumerate(((f, "art"), (f + s, "science"), (f + 2 * s, "desks"))):
        storey(kit, *p.HIGH, y, 2, rng, [(0, 2, what)], accent=1 + i, late=(0, 1) if i == 0 else ())
    middle = sum(p.WING) / 2
    room(kit, p.WING[0], middle, f, rng, "desks")
    room(kit, middle, p.WING[1], f, rng, "science", up=False, late=True)
    room(kit, p.WING[0], middle, f + s, rng, "art", late=True)
    room(kit, middle, p.WING[1], f + s, rng, "desks")
    room(kit, *p.HIGH, f, rng, "art", late=True)
    room(kit, *p.HIGH, f + s, rng, "science")
    room(kit, *p.HIGH, f + 2 * s, rng, "desks")
    for x in WALL_LAMPS:
        with kit.at(x, 2.95, 0.0):
            b.wall_lamp(kit)
    stairs(walls, kit)
    kit.asleep = usual
    pier(walls, kit)
    deck(walls, kit, *p.WING, p.WING_TOP, 0.0, -p.DEEP, rng, 3)
    deck(walls, kit, p.STAIRS[0], p.HIGH[1], p.TOP, 0.0, -p.DEEP, rng, 3)
    with kit.light(0.0):
        # The head of the tower goes back over the roof.
        kit.use("plaster", (1, 1, 1), "wall")
        kit.box((p.STAIRS[0], p.TOP - 0.3, -4.0), (p.STAIRS[1], p.TOP + 0.85, 0.5), 0.0, 0)
    # The other sides.
    for x, turn, top in ((p.WING[0], -90, p.WING_TOP), (p.STAIRS[0], -90, p.TOP)):
        with walls.at(x, 0.0, -p.DEEP / 2, turn=turn), walls.light(5.0):
            b.wall(walls, -p.DEEP / 2, p.DEEP / 2, 0.0 if x < p.STAIRS[0] else p.WING_TOP - 0.3, top, paint=b.BRICK[2])
    with b.both(walls, kit, 0.0, 0.0, -p.DEEP, turn=180):
        for x0, x1, floors, top in ((-p.WING[1], -p.WING[0], 2, p.WING_TOP), (-p.HIGH[1], -p.WING[1], 3, p.TOP)):
            with kit.light(2.0):
                kit.use("plaster", (1, 1, 1), "wall")
                b.wall(kit, x0, x1, 0.0, top, layer="plaster", by="wall")
            with kit.light(0.0):
                for i in range(floors):
                    for k in range(max(2, round((x1 - x0) / 2.2))):
                        n = max(2, round((x1 - x0) / 2.2))
                        flats._pale_window(kit, x0 + (k + 0.5) * (x1 - x0) / n, f + i * s + 1.0, 1.5, 1.5, WHITE, True)
    gable(walls, kit)


def gable(walls, kit):
    """The wing that stands out, its end of brick with the mosaic."""
    x0, x1 = p.GABLE
    z = p.GABLE_FRONT - p.FRONT
    half, top, rise = (x1 - x0) / 2, p.TOP, 0.9
    m = (x0 + x1) / 2
    long = z + p.DEEP
    with b.both(walls, kit, m, 0.0, z):
        with walls.light(9.0):
            b.wall(walls, -half, half, 0.0, top, paint=b.BRICK[2], gable=rise)
        with kit.light(0.0):
            kit.use("concrete", (0.68, 0.66, 0.61))
            slab(kit, -half, 0.0, -0.02, half, 0.5, 0.05)
            kit.use("concrete", b.STONE)
            for s in (-1, 1):
                kit.beam((s * (half + 0.1), top + 0.02, 0.0), (0.0, top + rise + 0.05, 0.0), 0.34, 0.12, 0.0)
        for s, turn in ((1, 90), (-1, -90)):
            with b.both(walls, kit, s * half, 0.0, -long / 2, turn=turn):
                with walls.light(6.0):
                    b.wall(walls, -long / 2, long / 2, 0.0, top, paint=b.BRICK[2])
                if s > 0:
                    with kit.light(0.0):
                        for i in range(3):
                            for k in range(4):
                                flats._pale_window(kit, (k - 1.5) * 3.0, p.FOOT + i * p.STOREY + 1.0, 2.0, 1.5, WHITE)
        for s in (-1, 1):
            with kit.light(2.0):
                kit.use("slates", b.TILE)
                row = lambda x, y: [(x, y, 0.1), (x, y, -long)][::s]
                kit.surface([row(s * (half + 0.25), top - 0.02), row(0.0, top + rise)])
        with b.both(walls, kit, 0.0, 0.0, -long, turn=180), walls.light(2.0):
            b.wall(walls, -half, half, 0.0, top, paint=b.BRICK[2], gable=rise)
        with walls.light(0.0):
            walls.use("brick", (0.62, 0.42, 0.32))
            walls.box((1.6, top, -long + 1.2), (2.6, top + 3.4, -long + 2.2), 0.0, 1)
        with kit.light(0.0):
            kit.use("steel", STEEL)
            kit.tube([(2.1, top + 3.3, -long + 1.7), (2.1, top + 4.8, -long + 1.7)], 0.02, 4)
    with kit.at(0.0, 0.0, z):
        mosaic.picture(kit, *p.MOSAIC)
        # Two lamps that shine on it from above, on arms.
        for x in (p.MOSAIC[0] + 1.3, p.MOSAIC[2] - 1.3):
            kit.use("steel", STEEL)
            kit.tube([(x, p.MOSAIC[3] + 0.4, 0.0), (x, p.MOSAIC[3] + 0.55, 0.7)], 0.018, 4)
            kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
            with kit.at(x, p.MOSAIC[3] + 0.48, 0.72):
                kit.turned([(0.0, -0.08), (0.08, -0.04), (0.06, 0.05)], 7)


# --- the gym and the covered way ----------------------------------------------------------------------

def gym(walls, kit):
    """The gym: brick below, a band of high windows above, thin piers."""
    x0, x1, z0, z1 = p.GYM
    long, wide, top = z1 - z0, x1 - x0, p.GYM_TOP
    bays = 6
    for x, turn, dense, near in ((x1, 90, 8.0, True), (x0, -90, 1.5, False)):
        with b.both(walls, kit, x, 0.0, (z0 + z1) / 2, turn=turn):
            step = long / bays
            holes = [(-long / 2 + i * step + 0.3, 3.7, -long / 2 + (i + 1) * step - 0.3, 6.7) for i in range(bays)]
            doors = (-long / 2 + 4.2 * step, -long / 2 + 4.8 * step)
            with walls.light(dense):
                b.wall(walls, -long / 2, long / 2, 0.0, 3.5, [(doors[0], 0.0, doors[1], 2.6)] if near else (),
                       paint=b.BRICK[2])
            with kit.light(dense):
                b.wall(kit, -long / 2, long / 2, 3.5, top, holes, layer="plaster", by="wall", deep=0.2)
            with kit.light(0.0):
                for i, (a, c_low, c, c_top) in enumerate(holes):
                    # Somebody trains at one end of the hall.
                    kit.asleep = 0.0 if near and i in (3, 4, 5) else 1.0
                    columns, rows = (6, 3) if near else (1, 1)
                    w, h = (c - a) / columns, (c_top - c_low) / rows
                    for k in range(columns):
                        for j in range(rows):
                            b.pane(kit, a + k * w, c_low + j * h, a + (k + 1) * w, c_low + (j + 1) * h, -0.15)
                    kit.use("plain", WHITE)
                    for k in range(columns + 1):
                        flat(kit, a + k * w - 0.03, c_low, a + k * w + 0.03, c_top, -0.12)
                    for j in range(rows + 1):
                        flat(kit, a, c_low + j * h - 0.03, c, c_low + j * h + 0.03, -0.118)
                if near:
                    kit.use("plaster", (1, 1, 1), "wall")
                    for i in range(bays + 1):
                        px = min(max(-long / 2 + i * step, -long / 2 + 0.16), long / 2 - 0.16)
                        kit.box((px - 0.16, 0.0, 0.0), (px + 0.16, top, 0.24), 0.0, 1)
                    _gym_wall(kit, -long / 2, step, doors)
    for z, turn in ((z1, 0), (z0, 180)):
        with b.both(walls, kit, (x0 + x1) / 2, 0.0, z, turn=turn):
            with walls.light(5.0):
                b.wall(walls, -wide / 2, wide / 2, 0.0, top, paint=b.BRICK[2], gable=1.1)
            with kit.light(0.0):
                kit.use("concrete", b.STONE)
                for s in (-1, 1):
                    kit.beam((s * (wide / 2 + 0.1), top + 0.02, 0.0), (0.0, top + 1.16, 0.0), 0.34, 0.12, 0.0)
                if turn == 0:
                    with kit.at(0.0, 4.3, 0.02):
                        shops.picture(kit, "ball", 1.5, 0.01, (0.24, 0.29, 0.33))
    for s in (-1, 1):
        with kit.light(1.5):
            kit.use("sheet", (0.66, 0.72, 0.7), size=1.4)
            m = (x0 + x1) / 2
            row = lambda x, y: [(x, y, z1 - 0.1), (x, y, z0 + 0.1)][::s]
            kit.surface([row(m + s * (wide / 2 + 0.3), top - 0.04), row(m, top + 1.06)])
    with kit.light(0.0):
        for i in range(4):
            kit.use("steel", (0.7, 0.73, 0.72))
            with kit.at((x0 + x1) / 2, top + 1.0, z0 + long * (i + 0.5) / 4):
                kit.turned([(0.3, 0.0), (0.3, 0.35), (0.5, 0.42), (0.25, 0.7), (0.0, 0.74)], 9)


def _gym_wall(kit, a, step, doors):
    """What there is on the wall towards the pitch: a goal and rings to aim
    at, a basket, a door, a bench along the wall."""
    chalk = (0.9, 0.89, 0.84)
    at = lambda i: a + (i + 0.5) * step
    kit.use("plain", chalk)
    m = at(1)
    for x0, y0, x1, y1 in ((m - 1.6, 0.0, m - 1.5, 2.1), (m + 1.5, 0.0, m + 1.6, 2.1), (m - 1.6, 2.0, m + 1.6, 2.1)):
        flat(kit, x0, y0, x1, y1, 0.012)
    for x, y, r in ((m - 1.05, 1.5, 0.34), (m + 1.05, 1.5, 0.34), (m, 0.75, 0.42)):
        kit.use("plain", (1, 1, 1), "accent")
        shops._round(kit, x, y, r, 0.013, 18, r - 0.09)
        kit.use("plain", chalk)
        shops._round(kit, x, y, r * 0.35, 0.014, 10)
    # The basket over the yard.
    with kit.at(at(2), 0.0, 0.0):
        hoop(kit)
    # The doors.
    d0, d1 = doors
    b.dark(kit, d0, 0.0, d1, 2.6, -0.15)
    kit.use("plain", (1, 1, 1), "accent")
    n = (d0 + d1) / 2
    for u, v in ((d0 + 0.05, n - 0.02), (n + 0.02, d1 - 0.05)):
        slab(kit, u, 0.05, -0.15, v, 2.1, -0.08)
        b.pane(kit, u + 0.2, 1.1, v - 0.2, 1.85, -0.075)
    kit.use("plain", WHITE)
    slab(kit, d0, 2.1, -0.15, d1, 2.2, -0.04)
    b.pane(kit, d0 + 0.05, 2.2, d1 - 0.05, 2.55, -0.12)
    kit.use("timber", OAK)
    for i in (3, 5):
        for z in (0.28, 0.4, 0.52):
            kit.box((at(i) - 1.9, 0.44, z - 0.05), (at(i) + 1.9, 0.48, z + 0.05), 0.0, 0)
        kit.use("concrete", (0.76, 0.74, 0.69))
        for s in (-1.5, 0.0, 1.5):
            kit.box((at(i) + s - 0.09, 0.0, 0.22), (at(i) + s + 0.09, 0.44, 0.56), 0.0, 1)
        kit.use("timber", OAK)


def hoop(kit):
    """A basket on brackets from a wall at z 0."""
    kit.use("steel", STEEL)
    for s in (-0.45, 0.45):
        kit.beam((s, 2.7, 0.0), (s, 3.25, 0.8), 0.05, 0.05, 0.0)
        kit.beam((s, 3.4, 0.0), (s, 3.4, 0.8), 0.05, 0.05, 0.0)
    kit.use("plain", (0.94, 0.93, 0.89))
    kit.box((-0.9, 2.9, 0.8), (0.9, 3.95, 0.84), 0.0, 0)
    kit.use("plain", (0.78, 0.34, 0.24))
    for x0, y0, x1, y1 in ((-0.3, 3.05, 0.3, 3.1), (-0.3, 3.45, 0.3, 3.5), (-0.3, 3.05, -0.25, 3.5),
                           (0.25, 3.05, 0.3, 3.5)):
        flat(kit, x0, y0, x1, y1, 0.846)
    ring = [(math.sin(t) * 0.23, 3.05, 1.1 + math.cos(t) * 0.23) for t in np.linspace(0, 2 * math.pi, 15)[:-1]]
    kit.use("steel", (0.8, 0.36, 0.24))
    kit.tube(ring, 0.011, 4, closed=True)
    kit.use("plain", (0.93, 0.93, 0.9))
    for t in np.linspace(0, 2 * math.pi, 9)[:-1]:
        kit.tube([(math.sin(t) * 0.22, 3.04, 1.1 + math.cos(t) * 0.22),
                  (math.sin(t + 0.5) * 0.14, 2.68, 1.1 + math.cos(t + 0.5) * 0.14)], 0.006, 3, caps=False)


def walkway(kit):
    """The roof over the way from the gym to the school, folded like a
    butterfly, on posts in the middle."""
    x0, x1, z0, z1 = p.WALKWAY
    m, high = (z0 + z1) / 2, 2.62
    with kit.light(6.0):
        kit.use("plaster", (1, 1, 1), "wall")
        line = [(z1, high + 0.3), (m, high), (z0, high + 0.3)]
        kit.surface([[(x, h, z) for z, h in line[::-1]] for x in (x0, x1)], flip=True)
        kit.surface([[(x0, h + 0.1, z) for z, h in line], [(x1, h + 0.1, z) for z, h in line]], flip=True)
    with kit.light(0.0):
        kit.use("plain", (1, 1, 1), "accent")
        for z, s in ((z1, 1), (z0, -1)):
            slab_z = (z, z + 0.03) if s > 0 else (z - 0.03, z)
            kit.box((x0, high + 0.24, slab_z[0]), (x1, high + 0.42, slab_z[1]), 0.0, 0)
        count = 6
        for i in range(count):
            x = x0 + 1.2 + (x1 - x0 - 2.2) * i / (count - 1)
            kit.use("steel", (0.9, 0.9, 0.87))
            kit.tube([(x, 0.0, m), (x, high + 0.05, m)], 0.05, 7)
            for s in (-1, 1):
                kit.tube([(x, high - 0.5, m), (x, high + 0.22, m + s * 0.95)], 0.025, 5)
        for i in range(3):
            kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
            with kit.at(x0 + (x1 - x0) * (i + 0.5) / 3, high - 0.02, m + 0.35):
                kit.turned([(0.0, -0.1), (0.1, -0.05), (0.11, 0.04)], 8)
