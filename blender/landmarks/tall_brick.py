# SPDX-License-Identifier: GPL-2.0-or-later
"""The landmarks that are built of brick or stone: a chimney and the boiler
house chimneys belong to, a water tower, a clock tower. Imported by build.py.

Each is written into two kits: `walls` gets the brickwork, which the game
paints in the colour of the ground's houses, `kit` all the rest. They stand
on the origin and face positive z."""
import math

import numpy as np

import buildings as b
from tall_kit import (COPING, SOOT, arched, bar, climb, hood, hung_lamp, iron_window, rail, round_, sill,
                      teeth)

WALL = ((1.0, 1.0, 1.0), "wall")
DARK = ((0.78, 0.74, 0.72), "wall")
DOOR = ((0.92, 0.92, 0.92), "accent")


def square(kit, half, low, high, layer, paint, by="own", edge=0.0):
    """A course of stone or brick around a square tower."""
    kit.use(layer, paint, by)
    kit.box((-half, low, -half), (half, high, half), edge, 0)


# --- chimneys -----------------------------------------------------------------------------

STACK = 34.0


def chimney(walls):
    """A round brick chimney on a square plinth, held by iron hoops, with two
    bands of paint and a crown black with soot. Everything of it is made of
    the materials of the ground, so that one mesh is enough."""
    walls.density = 0.0
    high, half = 4.3, 2.35
    for turn in (0, 90, 180, 270):
        with walls.at(turn=turn):
            field = (-1.35, 0.95, 1.35, 3.5, 0.9)
            with walls.at(0.0, 0.0, half):
                arched(walls, -half, half, 0.0, high, [field], deep=0.16, paint=WALL[0], by=WALL[1])
                walls.use("brick", *DARK)
                walls.box((-1.36, 0.9, -0.3), (1.36, 3.5, -0.16), 0.0, 0)
                hood(walls, field, wide=0.24, out=0.04)
                teeth(walls, -half, half, high - 0.5, 7, 0.5, 0.1)
    square(walls, half + 0.1, -0.1, 0.5, "granite", COPING)
    square(walls, half + 0.14, high, high + 0.22, "brick", *WALL)
    square(walls, half + 0.2, high + 0.22, high + 0.5, "granite", COPING)
    # Eight sides lead from the square to the round shaft.
    low = high + 0.5
    for k in range(8):
        with walls.at(turn=k * 45.0):
            r0, r1 = 2.14, 1.98
            w0, w1 = (r * math.tan(math.pi / 8) for r in (r0, r1))
            walls.use("brick", *WALL)
            walls.add([(-w0, low, r0), (w0, low, r0), (w1, low + 1.5, r1), (-w1, low + 1.5, r1)], [[0, 1, 2, 3]],
                      [(-w0, low), (w0, low), (w1, low + 1.5), (-w1, low + 1.5)])
    low += 1.5
    sides = 18
    walls.use("granite", COPING)
    walls.turned([(2.0, low - 0.04), (2.24, low - 0.04), (2.24, low + 0.2), (1.9, low + 0.3)], sides)
    top = STACK - 2.2

    def radius(y):
        return 1.95 + (1.2 - 1.95) * (y - low) / (top - low)

    # The shaft, piece by piece between its hoops; the last ones carry soot.
    levels = np.linspace(low + 0.2, top, 9)
    for i, (y0, y1) in enumerate(zip(levels, levels[1:])):
        paint, by = WALL
        if i in (5, 7):
            paint, by = (0.95, 0.95, 0.95), "accent"
        elif i == 6:
            paint, by = (0.93, 0.9, 0.84), "own"
        else:
            paint = tuple(c * (1.0 - 0.03 * i) for c in paint)
        walls.use("brick", paint, by)
        walls.turned([(radius(y0), y0), (radius(y1), y1)], sides)
        walls.use("asphalt", (0.75, 0.72, 0.7))
        walls.turned([(radius(y0) + 0.055, y0 - 0.09), (radius(y0) + 0.055, y0 + 0.09), (radius(y0), y0 + 0.09)],
                     sides)
    # The crown.
    walls.use("brick", (0.5, 0.47, 0.46), "wall")
    walls.turned([(1.2, top), (1.2, top + 0.5), (1.32, top + 0.5), (1.32, top + 0.75)], sides)
    for k in range(sides):
        with walls.at(turn=(k + 0.5) * 360.0 / sides):
            walls.box((-0.1, top + 0.25, 1.1), (0.1, top + 0.75, 1.42), 0.0, 1)
    walls.turned([(1.3, top + 0.75), (1.5, top + 0.75), (1.5, top + 1.05), (1.6, top + 1.05), (1.6, top + 1.6)], sides)
    walls.use("cast", SOOT)
    walls.turned([(1.66, top + 1.6), (1.66, top + 1.85), (1.4, STACK), (1.02, STACK), (0.95, top + 0.6)], sides)
    walls.use("cast", (0.05, 0.05, 0.05))
    walls.disc(1.0, top + 0.6, 10)
    # A ladder, a lamp on each side and a rod for the lightning.
    walls.use("asphalt", (0.8, 0.78, 0.76))
    with walls.at(turn=24.0):
        climb(walls, (0.0, low, radius(low) + 0.22), (0.0, STACK - 0.2, 1.84), step=0.75, thick=0.05)
    for k in range(3):
        walls.use("asphalt", (0.7, 0.7, 0.7))
        bar(walls, round_(k * 120 + 60, 1.55, top + 1.5), round_(k * 120 + 60, 1.55, STACK + 1.5), 0.05)
    for k in range(4):
        with walls.at(turn=k * 90.0 + 45.0):
            walls.use("asphalt", (0.7, 0.7, 0.7))
            walls.box((-0.05, top - 0.5, 1.15), (0.05, top - 0.42, 1.62), 0.0)
            walls.use("cast", (1.0, 0.93, 0.8), "lamp")
            walls.box((-0.13, top - 0.42, 1.42), (0.13, top - 0.14, 1.68), 0.0)


def chimney_lamps():
    return [((math.sin(a) * 1.85, STACK - 2.3, math.cos(a) * 1.85),
             0.12) for a in np.arange(4) * math.pi / 2 + math.pi / 4]


# --- the boiler house -----------------------------------------------------------------------

HALL, HALL_DEEP, HALL_EAVE, HALL_RIDGE = 8.6, 8.4, 6.4, 9.4


def boiler_house(walls, kit):
    """A hall of five bays under a roof with glass along its ridge; behind it
    the duct that takes the smoke to the chimneys. Its front lies at 8.4."""
    walls.density = kit.density = 0.0
    half, eave, ridge, deep = HALL, HALL_EAVE, HALL_RIDGE, HALL_DEEP
    bays = 6
    wide = 2 * half / bays
    door = 4
    for back in (False, True):
        with walls.at(0.0, 0.0, 0.0 if back else deep, turn=180 if back else 0), \
                kit.at(0.0, 0.0, 0.0 if back else deep, turn=180 if back else 0):
            holes = []
            for i in range(bays):
                x = -half + (i + 0.5) * wide
                if i == door and not back:
                    holes.append((x - 1.15, 0.0, x + 1.15, 4.3, 0.85))
                else:
                    holes.append((x - 0.82, 1.3, x + 0.82, 5.0, 0.82))
            arched(walls, -half, half, 0.0, eave, holes, deep=0.2, paint=WALL[0], by=WALL[1])
            for i, h in enumerate(holes):
                x = (h[0] + h[2]) / 2
                walls.use("brick", *DARK)
                hood(walls, h, wide=0.26, out=0.05)
                if i == door and not back:
                    _double_door(kit, x, h)
                    with kit.at(x, h[3] + 0.35, 0.02):
                        hung_lamp(kit, 0.7, 1.3)
                else:
                    iron_window(kit, h, across=4, up=8)
                    sill(kit, h)
            for i in range(bays + 1):
                x = -half + i * wide
                walls.use("brick", *WALL)
                walls.box((x - 0.24, 0.0, -0.05), (x + 0.24, eave - 0.45, 0.16), 0.0, 1)
            walls.use("brick", *DARK)
            walls.box((-half - 0.2, 0.0, -0.02), (half + 0.2, 0.7, 0.2), 0.0, 0)
            walls.use("brick", *WALL)
            walls.box((-half - 0.1, eave - 0.2, -0.3), (half + 0.1, eave + 0.05, 0.3), 0.0, 0)
            if not back:
                teeth(walls, -half, half, eave - 0.5, 36, 0.3, 0.16)
    for s in (-1, 1):
        with walls.at(s * half, 0.0, deep / 2, turn=90 * s), kit.at(s * half, 0.0, deep / 2, turn=90 * s):
            h = (-1.0, 1.3, 1.0, 5.8, 1.0)
            arched(walls, -deep / 2, deep / 2, 0.0, eave, [h], deep=0.2, paint=WALL[0], by=WALL[1],
                   gable=ridge - eave)
            walls.use("brick", *DARK)
            hood(walls, h, wide=0.26, out=0.05)
            iron_window(kit, h, across=5, up=9)
            sill(kit, h)
            walls.box((-deep / 2 - 0.2, 0.0, -0.02), (deep / 2 + 0.2, 0.7, 0.18), 0.0, 0)
            # Coping along the gable.
            kit.use("concrete", COPING)
            for t in (-1, 1):
                kit.beam((t * (deep / 2 + 0.3), eave - 0.05, -0.05), (0.0, ridge + 0.25, -0.05), 0.5, 0.18, 0.0)
    # The roof and its lantern.
    for s in (-1, 1):
        kit.use("slates", (0.78, 0.8, 0.85))
        front, mid = (deep + 0.35, 0.95) if s > 0 else (-0.35, -0.95)
        rows = [[(x, eave - 0.02 if k == 0 else ridge - (ridge - eave) * 0.95 / (deep / 2), front if k == 0
                  else deep / 2 + mid) for x in np.linspace(-half + 0.1, half - 0.1, 5)] for k in (0, 1)]
        kit.surface(rows, flip=s < 0)
    lantern = half - 1.6
    y = ridge - 0.75
    kit.use("sheet", (0.5, 0.52, 0.53))
    kit.box((-lantern, y, deep / 2 - 0.95), (lantern, y + 0.5, deep / 2 + 0.95), 0.0, 0)
    for s in (-1, 1):
        with kit.at(0.0, 0.0, deep / 2, turn=0 if s > 0 else 180):
            iron_window(kit, (-lantern + 0.1, y + 0.5, lantern - 0.1, y + 1.35), 0.93, 16, 2)
            kit.use("sheet", (0.56, 0.58, 0.6))
            kit.surface([[(-lantern - 0.2, y + 1.33, 1.25), (lantern + 0.2, y + 1.33, 1.25)],
                         [(-lantern - 0.2, y + 1.85, 0.0), (lantern + 0.2, y + 1.85, 0.0)]])
        kit.use("sheet", (0.5, 0.52, 0.53))
        with kit.at(s * lantern, 0.0, deep / 2, turn=90 * s):
            kit.add([(-0.95, y + 0.5, 0.0), (0.95, y + 0.5, 0.0), (0.95, y + 1.4, 0.0), (0.0, y + 1.85, 0.0),
                     (-0.95, y + 1.4, 0.0)], [[0, 1, 2, 3, 4]], [(0, 0), (1.9, 0), (1.9, 1), (1, 1.4), (0, 1)])
    for x in (-4.6, 0.0, 4.6):
        with kit.at(x, y + 1.7, deep / 2):
            kit.use("steel", (0.6, 0.62, 0.62))
            kit.turned([(0.3, 0.0), (0.3, 0.6), (0.42, 0.6), (0.42, 0.72), (0.0, 1.02)], 10)
    # A pipe that lets off steam, and gutters with their pipes.
    kit.use("iron", (0.85, 0.85, 0.85))
    for s in (-1, 1):
        z = deep + 0.42 if s > 0 else -0.42
        bar(kit, (-half - 0.1, eave, z), (half + 0.1, eave, z), 0.16, 0.14)
        for x in (-half + 0.35, half - 0.35):
            bar(kit, (x, eave, z - s * 0.16), (x, 0.0, z - s * 0.16), 0.11)
    kit.use("steel", (0.62, 0.6, 0.56))
    kit.tube([(6.9, 6.4, 2.2), (6.9, 11.4, 2.2)], 0.16, 8)
    # The duct to the chimneys.
    walls.use("brick", *DARK)
    walls.box((-5.6, 0.0, -2.6), (5.6, 2.7, -1.1), 0.0, 0)
    walls.box((-4.3, 0.0, -1.2), (-2.7, 2.7, 0.0), 0.0, 2)
    kit.use("concrete", COPING)
    kit.box((-5.7, 2.7, -2.7), (5.7, 2.9, -1.0), 0.0, 0)


def _double_door(kit, x, h):
    """Two leaves of boards under an arch with glass in it."""
    y = h[3] - h[4] - 0.05
    iron_window(kit, (h[0], y, h[2], h[3], h[4]), across=6, up=2)
    b.dark(kit, h[0], 0.0, h[2], y, -0.17)
    kit.use("plain", *DOOR)
    kit.box((h[0], y - 0.08, -0.16), (h[2], y + 0.08, -0.02), 0.0, 0)
    for s in (-1, 1):
        a, c = sorted((x + s * 0.01, x + s * (h[2] - h[0]) / 2))
        kit.use("plain", *DOOR)
        kit.box((a, 0.05, -0.15), (c, y - 0.08, -0.09), 0.0, 1)
        kit.use("plain", tuple(v * 0.86 for v in DOOR[0]), DOOR[1])
        for low in (0.25, y * 0.5, y - 0.35):
            kit.box((a + 0.04, low - 0.08, -0.09), (c - 0.04, low + 0.08, -0.05), 0.0, 0)
        kit.use("iron")
        kit.box((x + s * 0.12 - 0.02, 1.0, -0.06), (x + s * 0.12 + 0.02, 1.3, 0.02), 0.0, 1)


def boiler_lamps():
    return [((-HALL + 4.5 * 2 * HALL / 6, 4.5, HALL_DEEP + 0.9), 0.5), ((-4.0, 4.6, HALL_DEEP + 1.2), 0.3)]


# --- the water tower ------------------------------------------------------------------------

TANK = (18.2, 24.6)


def water_tower(walls, kit):
    """An eight-sided shaft of brick that carries a riveted tank under a
    pointed roof, with a gallery around its foot."""
    walls.density = kit.density = 0.0
    sides = 8
    tan = math.tan(math.pi / sides)
    shoulder = TANK[0] - 1.9
    for k in range(sides):
        turn = k * 360.0 / sides
        with walls.at(turn=turn), kit.at(turn=turn):
            r = 3.55
            w = r * tan
            with walls.at(0.0, 0.0, r), kit.at(0.0, 0.0, r):
                # Windows climb round the shaft with the stairs inside.
                holes = []
                if k == 0:
                    holes.append((-0.75, 0.5, 0.75, 3.35, 0.75))
                elif k % 2 == 0:
                    holes.append((-0.38, 2.6, 0.38, 4.5, 0.38))
                for at in (5.9 + (k % 4) * 0.9, 11.4 + (k % 4) * 0.9):
                    if k % 2 == 0 or at > 11.0:
                        holes.append((-0.38, at, 0.38, at + 1.9, 0.38))
                arched(walls, -w, w, 0.0, shoulder, holes, deep=0.2, paint=WALL[0], by=WALL[1], parts=6)
                for h in holes:
                    walls.use("brick", *DARK)
                    hood(walls, h, wide=0.2, out=0.04, parts=6)
                    if h[1] < 1.0:
                        iron_window(kit, (h[0], 2.5, h[2], h[3], h[4]), across=4, up=2)
                        b.dark(kit, h[0], 0.5, h[2], 2.5, -0.17)
                        for s in (-1, 1):
                            kit.use("plain", *DOOR)
                            a, c = sorted((s * 0.01, s * 0.75))
                            kit.box((a, 0.5, -0.15), (c, 2.5, -0.08), 0.0, 1)
                    else:
                        iron_window(kit, h, across=2, up=5)
                        sill(kit, h)
                # Arches carry the shaft out to the gallery.
                walls.use("brick", *WALL)
                for i in range(3):
                    x = (i - 1) * 2 * w / 3
                    walls.box((x - 0.17, shoulder - 1.1, 0.0), (x + 0.17, shoulder, 0.34), 0.0, 1)
            # A pillar at every corner, broad at its foot.
            with walls.at(turn=180.0 / sides):
                out = r / math.cos(math.pi / sides)
                walls.use("brick", *WALL)
                walls.box((-0.42, 0.0, out - 0.4), (0.42, 2.9, out + 0.42), 0.0, 1)
                walls.box((-0.34, 2.9, out - 0.4), (0.34, shoulder, out + 0.16), 0.0, 1)
                walls.use("granite", COPING)
                walls.box((-0.46, 2.9, out - 0.4), (0.46, 3.08, out + 0.46), 0.0, 0)
    with walls.at(turn=22.5), kit.at(turn=22.5):
        walls.use("granite", (0.8, 0.78, 0.74))
        walls.turned([(4.35, -0.1), (4.35, 0.45), (4.2, 0.55), (3.6, 0.55)], sides)
        for y in (5.1, 10.5):
            walls.use("brick", *DARK)
            walls.turned([(3.75, y), (4.0, y), (4.0, y + 0.3), (3.75, y + 0.36)], sides)
    # Steps up to the door.
    kit.use("concrete", COPING)
    for i in range(3):
        kit.box((-1.0, 0.0, 4.0), (1.0, 0.5 - i * 0.16, 4.75 + i * 0.3), 0.0, 0)
    with kit.at(0.0, 3.75, 3.62):
        hung_lamp(kit, 0.6, 1.1)
    # The brickwork flares out under the gallery.
    low, high = TANK
    walls.use("brick", *WALL)
    walls.turned([(3.8, shoulder - 0.05), (4.25, shoulder + 0.02), (4.25, shoulder + 0.5), (4.6, shoulder + 0.5),
                  (4.6, shoulder + 1.0), (5.0, shoulder + 1.0), (5.0, shoulder + 1.45)], 32)
    walls.use("granite", COPING)
    walls.turned([(5.0, low - 0.45), (5.6, low - 0.45), (5.6, low - 0.2), (4.8, low - 0.12)], 32)
    kit.use("iron", (0.62, 0.64, 0.64))
    ring = [round_(360.0 * k / 24, 5.5, low - 0.2) for k in range(25)]
    rail(kit, ring, 1.05, 2.0, 0.05, 3)
    # The tank: plates in rows, strips where they meet, and hoops.
    r = 4.72
    kit.use("steel", (1, 1, 1), "accent")
    rows = np.linspace(low - 0.15, high, 5)
    for i, (y0, y1) in enumerate(zip(rows, rows[1:])):
        kit.use("steel", (0.98, 0.98, 0.98) if i % 2 else (0.9, 0.9, 0.9), "accent")
        kit.turned([(r + 0.03 * (i % 2), y0), (r + 0.03 * (i % 2), y1)], 32)
        for k in range(12):
            with kit.at(turn=k * 30 + (15 if i % 2 else 0)):
                kit.box((-0.09, y0, r), (0.09, y1, r + 0.06), 0.0, 1)
    for y in rows[1:-1]:
        kit.use("steel", (0.8, 0.8, 0.8), "accent")
        kit.turned([(r, y - 0.1), (r + 0.09, y - 0.1), (r + 0.09, y + 0.1), (r, y + 0.1)], 32)
    # Small panes under the eave light up the room around the tank.
    for k in range(16):
        with kit.at(turn=(k + 0.5) * 22.5):
            iron_window(kit, (-0.42, high - 1.15, 0.42, high - 0.35), r + 0.03, 3, 2, paint=(0.92, 0.9, 0.84))
            kit.use("plain", (0.92, 0.9, 0.84))
            for x in (-0.47, 0.47):
                kit.box((x - 0.05, high - 1.22, r), (x + 0.05, high - 0.28, r + 0.12), 0.0, 1)
            for y in (high - 1.2, high - 0.32):
                kit.box((-0.5, y - 0.05, r), (0.5, y + 0.05, r + 0.13), 0.0, 0)
    kit.use("iron", (0.62, 0.64, 0.64))
    with kit.at(turn=38):
        climb(kit, (0.0, low - 0.1, r + 0.28), (0.0, high + 0.2, r + 0.28), step=0.55)
    # The roof, the lantern on it and the vane.
    kit.use("timber", (0.78, 0.76, 0.7))
    kit.turned([(r, high - 0.05), (r + 0.62, high + 0.08)], 32)
    kit.use("plain", (0.92, 0.9, 0.84))
    kit.turned([(r + 0.62, high + 0.08), (r + 0.66, high + 0.24)], 32)
    kit.use("slates", (0.7, 0.73, 0.78))
    for (r0, y0), (r1, y1) in zip(((r + 0.68, high + 0.22), (3.6, high + 1.9), (2.1, high + 4.0)),
                                  ((3.6, high + 1.9), (2.1, high + 4.0), (1.05, high + 5.9))):
        kit.turned([(r0, y0), (r1, y1)], 32)
    top = high + 5.9
    kit.use("plain", (0.92, 0.9, 0.84))
    kit.turned([(1.12, top - 0.05), (1.12, top + 0.15), (0.9, top + 0.2)], 12)
    for k in range(8):
        with kit.at(turn=k * 45):
            iron_window(kit, (-0.34, top + 0.15, 0.34, top + 1.25), 0.83, 2, 3, paint=(0.92, 0.9, 0.84))
    kit.use("steel", (0.82, 0.82, 0.82), "accent")
    kit.turned([(1.25, top + 1.22), (1.28, top + 1.3), (0.7, top + 1.9), (0.1, top + 2.9), (0.0, top + 2.95)], 16)
    kit.use("iron", (0.7, 0.66, 0.5))
    bar(kit, (0.0, top + 2.8, 0.0), (0.0, top + 4.5, 0.0), 0.07)
    with kit.at(0.0, top + 3.3, 0.0):
        kit.turned([(0.0, -0.2), (0.2, 0.0), (0.0, 0.2)], 8)
    with kit.at(0.0, top + 4.1, 0.0, turn=32):
        for flip in (False, True):
            ring = [(-0.9, 0.0, 0.0), (-0.6, 0.06, 0.0), (0.15, 0.06, 0.0), (0.3, 0.36, 0.0), (0.95, 0.3, 0.0),
                    (0.95, -0.3, 0.0), (0.3, -0.3, 0.0), (0.15, -0.06, 0.0), (-0.6, -0.06, 0.0)][::-1]
            kit.add(ring, [list(range(9))[::-1] if flip else list(range(9))], [(x[0], x[1]) for x in
                                                                              (ring[::-1] if flip else ring)])


def water_lamps():
    near = [((math.sin(a) * 6.0, TANK[0] + 2.6, math.cos(a) * 6.0), 0.2) for a in np.arange(6) * math.pi / 3 + 0.5]
    return near + [((0.0, 3.7, 4.3), 0.35)]


# --- the clock tower ------------------------------------------------------------------------

CLOCK, DIAL = 25.2, 1.72
SHAFT = 3.05


def clock_tower(walls, kit):
    """A square tower with a belfry, a dial on every side and a steep roof
    with a lantern. Its hands are put up by the game."""
    walls.density = kit.density = 0.0
    half, belfry, stage, top = SHAFT, 17.4, 22.6, 27.9
    square(walls, half + 0.45, -0.1, 0.7, "granite", COPING)
    square(walls, half + 0.3, 0.7, 1.9, "granite", (0.9, 0.87, 0.81))
    square(walls, half + 0.36, 1.9, 2.1, "granite", COPING)
    for turn in (0, 90, 180, 270):
        front = turn == 0
        with walls.at(turn=turn), kit.at(turn=turn), walls.at(0.0, 0.0, half), kit.at(0.0, 0.0, half):
            holes = [(-0.5, 9.2, 0.5, 11.9, 0.5), (-0.5, 13.4, 0.5, 16.0, 0.5)]
            if not front:
                holes.append((-0.5, 3.6, 0.5, 6.4, 0.5))
            arched(walls, -half, half, 2.1, belfry, holes, deep=0.24, paint=WALL[0], by=WALL[1])
            for h in holes:
                walls.use("granite", COPING)
                hood(walls, h, wide=0.26, out=0.06, feet=1.6)
                iron_window(kit, h, across=2, up=6, paint=(0.92, 0.9, 0.84))
                sill(kit, h)
            # Two long openings of the belfry, with slats.
            tall = [(s * 1.12 - 0.72, belfry + 0.9, s * 1.12 + 0.72, stage - 0.55, 0.72) for s in (-1, 1)]
            arched(walls, -half, half, belfry, stage, tall, deep=0.3, paint=WALL[0], by=WALL[1])
            for h in tall:
                walls.use("granite", COPING)
                hood(walls, h, wide=0.2, out=0.08, feet=2.4)
                b.pane(kit, h[0], h[1], h[2], h[3], -0.5)
                for i in range(8):
                    y = h[1] + 0.25 + i * 0.42
                    kit.use("timber", (0.78, 0.76, 0.7)).shade(0.08)
                    kit.surface([[(h[0], y, -0.06), (h[2], y, -0.06)], [(h[0], y + 0.26, -0.34),
                                                                       (h[2], y + 0.26, -0.34)]])
                kit.use("concrete", COPING)
                kit.box((h[0] - 0.1, h[1] - 0.16, -0.3), (h[2] + 0.1, h[1], 0.12), 0.0, 0)
            # The stage with the dial.
            walls.use("brick", *WALL)
            out = 0.22
            walls.surface([[(x, y, out) for x in np.linspace(-half - out, half + out, 6)]
                           for y in np.linspace(stage, top, 6)])
            _dial(walls, kit, out)
            if front:
                _portal(walls, kit)
            walls.use("granite", COPING)
            teeth(walls, -half - 0.2, half + 0.2, stage - 0.42, 14, 0.42, 0.2)
            teeth(walls, -half - 0.4, half + 0.4, top - 0.45, 16, 0.45, 0.42)
    # Quoins at the corners, courses around the tower.
    for sx in (-1, 1):
        for sz in (-1, 1):
            count = 20
            for i in range(count):
                y = 2.1 + i * (stage - 2.5) / count
                long, short = (0.78, 0.46) if i % 2 else (0.46, 0.78)
                walls.use("granite", COPING).shade(0.06)
                walls.box((sx * (half + 0.05), y + 0.02, sz * (half + 0.05)),
                          (sx * (half + 0.05 - long), y + (stage - 2.5) / count - 0.02, sz * (half + 0.05 - short)),
                          0.0, 1)
    for y, high, out in ((8.1, 0.3, 0.14), (belfry, 0.34, 0.18), (stage, 0.28, 0.4), (top, 0.36, 0.62)):
        square(walls, half + out, y, y + high, "granite", COPING)
    _spire(kit, half + 0.62, top + 0.36)


def _dial(walls, kit, z):
    """A white dial in a ring of stone, with strokes for the hours."""
    with kit.at(0.0, CLOCK, z, tilt=90):
        kit.use("concrete", COPING)
        kit.turned([(DIAL + 0.42, 0.0), (DIAL + 0.42, 0.12), (DIAL + 0.22, 0.22), (DIAL, 0.22), (DIAL, 0.05)], 28)
        for r0, r1 in ((DIAL + 0.02, 1.1), (1.1, 0.4), (0.4, 0.0)):
            kit.use("plain", (0.97, 0.95, 0.88))
            kit.turned([(r0, 0.06), (r1, 0.06)], 28)
        kit.use("plain", (0.13, 0.13, 0.14))
        kit.turned([(DIAL - 0.08, 0.07), (DIAL - 0.14, 0.07)], 28)
        kit.turned([(DIAL - 0.62, 0.07), (DIAL - 0.66, 0.07)], 28)
    for k in range(12):
        with kit.at(0.0, CLOCK, z + 0.07, roll=k * 30):
            kit.use("plain", (0.13, 0.13, 0.14))
            w = 0.09 if k % 3 == 0 else 0.045
            kit.add([(-w, DIAL - 0.56, 0.0), (w, DIAL - 0.56, 0.0), (w * 1.25, DIAL - 0.2, 0.0),
                     (-w * 1.25, DIAL - 0.2, 0.0)], [[0, 1, 2, 3]], [(0, 0), (0.1, 0), (0.1, 0.4), (0, 0.4)])
    # Corner pieces fill the square around it.
    walls.use("granite", COPING)
    for s in (-1, 1):
        walls.box((s * 2.55, CLOCK - 2.3, z), (s * 3.0, CLOCK + 2.3, z + 0.1), 0.0, 1)


def hand(kit):
    """A hand of the clock that points up, one metre long, its shaft on the
    origin."""
    kit.density = 0.0
    kit.use("plain", (0.1, 0.1, 0.11))
    for z in (0.0, 0.03):
        kit.add([(-0.05, -0.22, z), (0.05, -0.22, z), (0.085, 0.45, z), (0.03, 0.8, z), (0.0, 1.0, z), (-0.03, 0.8, z),
                 (-0.085, 0.45, z)], [list(range(7)) if z else list(range(7))[::-1]],
                [(0, 0)] * 7)
    with kit.at(tilt=90):
        kit.turned([(0.14, 0.0), (0.14, 0.05), (0.0, 0.07)], 10)


def _portal(walls, kit):
    """The door, between pillars under a small gable."""
    h = (-0.85, 0.0, 0.85, 3.1, 0.85)
    walls.use("granite", (0.9, 0.87, 0.81))
    for s in (-1, 1):
        walls.box((s * 0.85, 0.0, 0.0), (s * 1.45, 3.35, 0.62), 0.0, 1)
    walls.use("granite", COPING)
    walls.box((-1.65, 3.35, 0.0), (1.65, 3.7, 0.72), 0.0, 0)
    walls.prism([(-1.65, 3.7), (1.65, 3.7), (0.0, 4.7)], 0.0, 0.62, 0.0)
    with walls.at(0.0, 0.0, 0.5):
        arched(walls, -0.85, 0.85, 0.0, 3.35, [h], deep=0.14, layer="granite", paint=(0.9, 0.87, 0.81))
    with kit.at(0.0, 0.0, 0.5):
        iron_window(kit, (-0.85, 2.3, 0.85, 3.1, 0.85), -0.1, 6, 2)
        for s in (-1, 1):
            kit.use("plain", *DOOR)
            a, c = sorted((s * 0.01, s * 0.85))
            kit.box((a, 0.05, -0.16), (c, 2.3, -0.08), 0.0, 1)
            kit.use("plain", tuple(v * 0.82 for v in DOOR[0]), DOOR[1])
            for y0, y1 in ((0.25, 0.95), (1.15, 2.1)):
                kit.box((a + 0.13, y0, -0.08), (c - 0.13, y1, -0.05), 0.0, 1)
    kit.use("concrete", COPING)
    for i in range(3):
        kit.box((-1.6, -0.1, 0.5), (1.6, 0.3 - i * 0.14, 1.1 + i * 0.3), 0.0, 0)
    with kit.at(0.0, 3.5, 0.72):
        hung_lamp(kit, 0.5)


def _spire(kit, half, low):
    """A steep roof that flares over the eaves, with a small gable on every
    side and a lantern."""
    steps = [(half + 0.1, low), (half - 0.75, low + 0.95), (half - 1.45, low + 2.9), (1.0, low + 5.6)]
    for turn in (0, 90, 180, 270):
        with kit.at(turn=turn):
            kit.use("slates", (0.72, 0.76, 0.8))
            for (a, y0), (c, y1) in zip(steps, steps[1:]):
                kit.surface([[(-a, y0, a), (0.0, y0, a), (a, y0, a)], [(-c, y1, c), (0.0, y1, c), (c, y1, c)]])
            kit.use("timber", (0.7, 0.68, 0.62))
            kit.add([(half + 0.1, low - 0.02, half + 0.1), (-half - 0.1, low - 0.02, half + 0.1),
                     (-half + 0.3, low - 0.02, half - 0.3),
                     (half - 0.3, low - 0.02, half - 0.3)], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 0.4), (0, 0.4)])
            # Ridges of lead.
            kit.use("steel", (0.62, 0.65, 0.66))
            for (a, y0), (c, y1) in zip(steps, steps[1:]):
                bar(kit, (a, y0 + 0.02, a), (c, y1 + 0.02, c), 0.16, 0.1)
            # A gable with a small window.
            z = half - 0.95
            kit.use("plain", (0.92, 0.9, 0.84))
            kit.box((-0.55, low + 1.1, z - 1.3), (0.55, low + 2.15, z), 0.0, 1)
            kit.add([(-0.62, low + 2.15, z), (0.62, low + 2.15, z), (0.0, low + 2.95, z)], [[0, 1, 2]],
                    [(0, 0), (1.2, 0), (0.6, 0.8)])
            iron_window(kit, (-0.34, low + 1.3, 0.34, low + 2.1), z + 0.005, 2, 2, paint=(0.92, 0.9, 0.84))
            kit.use("slates", (0.72, 0.76, 0.8))
            for s in (-1, 1):
                kit.surface([[(s * 0.78, low + 2.05, z + 0.15), (s * 0.78, low + 2.05, z - 1.2)],
                             [(0.0, low + 3.05, z + 0.15), (0.0, low + 3.05, z - 1.6)]], flip=s < 0)
    y = low + 5.6
    kit.use("steel", (0.62, 0.65, 0.66))
    kit.box((-1.12, y - 0.1, -1.12), (1.12, y + 0.12, 1.12), 0.0, 0)
    for turn in (0, 90, 180, 270):
        with kit.at(turn=turn):
            iron_window(kit, (-0.62, y + 0.12, 0.62, y + 1.5), 0.72, 2, 3, paint=(0.92, 0.9, 0.84))
            kit.use("plain", (0.92, 0.9, 0.84))
            kit.box((0.6, y + 0.1, 0.6), (0.82, y + 1.55, 0.82), 0.0, 1)
    kit.use("steel", (0.9, 0.9, 0.9), "accent")
    for turn in (0, 90, 180, 270):
        with kit.at(turn=turn):
            kit.surface([[(-1.08, y + 1.5, 1.08), (1.08, y + 1.5, 1.08)],
                         [(-0.45, y + 2.3, 0.45), (0.45, y + 2.3, 0.45)],
                         [(-0.1, y + 3.7, 0.1), (0.1, y + 3.7, 0.1)]])
    kit.use("iron", (0.8, 0.68, 0.36))
    bar(kit, (0.0, y + 3.6, 0.0), (0.0, y + 5.2, 0.0), 0.08)
    with kit.at(0.0, y + 4.2, 0.0):
        kit.turned([(0.0, -0.26), (0.19, -0.18), (0.26, 0.0), (0.19, 0.18), (0.0, 0.26)], 10)


def clock_lamps():
    """Small lamps shine on every dial, and one over the door."""
    out = []
    for a in np.arange(4) * math.pi / 2:
        for side in (-0.9, 0.9):
            x, z = math.sin(a) * (SHAFT + 1.5) + math.cos(a) * side, math.cos(a) * (SHAFT + 1.5) - math.sin(a) * side
            out.append(((x, CLOCK + 2.3, z), 0.55))
    return out + [((0.0, 3.4, SHAFT + 1.3), 0.35)]
