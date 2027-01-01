# SPDX-License-Identifier: GPL-2.0-or-later
"""The landmarks that are built of iron: a gas holder in its guide frame and a
large crane of the docks. Imported by build.py.

They stand on the origin. "accent" is the paint of the ground, "first" the one
the game mixes from it for the bell of the gas holder."""
import math

import numpy as np

import buildings as b
from tall_kit import COPING, bar, climb, hung_lamp, iron_window, lace, rail, round_

FRAME = ((0.86, 0.86, 0.86), "accent")
BELL = "first"


# --- the gas holder -------------------------------------------------------------------------

COLUMNS, FRAME_HIGH = 12, 29.0
OUTER, INNER = 9.0, 8.15
## Radius, foot and top of each lift of the bell, the lowest first.
LIFTS = ((7.5, 2.0, 7.7), (7.22, 7.7, 13.3), (6.94, 13.3, 18.7))


def gas_holder(walls, kit):
    """A bell of riveted plates in three lifts, which has sunk part of the way
    into its tank, inside a ring of lattice columns."""
    walls.density = kit.density = 0.0
    sides = 30
    # The tank is a ring of brick, with a pier under every column.
    walls.use("brick", (1, 1, 1), "wall")
    walls.turned([(8.1, 0.0), (8.1, 2.1)], sides)
    walls.use("granite", COPING)
    walls.turned([(8.1, 2.06), (8.3, 2.06), (8.3, 2.36), (7.62, 2.4)], sides)
    for k in range(COLUMNS):
        with walls.at(turn=k * 30.0 + 15.0):
            walls.use("brick", (0.86, 0.83, 0.82), "wall")
            walls.box((-0.75, -0.1, 7.9), (0.75, 1.5, OUTER + 0.25), 0.0, 1)
            walls.use("granite", COPING)
            walls.box((-0.85, 1.5, 7.9), (0.85, 1.75, OUTER + 0.35), 0.0, 0)
        # Flat pillars between them.
        with walls.at(turn=k * 30.0):
            walls.use("brick", (0.9, 0.88, 0.87), "wall")
            walls.box((-0.4, 0.0, 8.0), (0.4, 2.1, 8.24), 0.0, 1)
    _bell(kit, sides)
    _guide_frame(kit)


def _bell(kit, sides):
    for i, (r, low, high) in enumerate(LIFTS):
        rows = np.linspace(low, high, 4)
        for j, (y0, y1) in enumerate(zip(rows, rows[1:])):
            shade = 0.93 + 0.05 * (j % 2) - 0.05 * (2 - i)
            kit.use("steel", (shade, shade, shade), BELL)
            kit.turned([(r, y0), (r, y1)], sides)
            kit.use("steel", (shade * 0.9,) * 3, BELL)
            for k in range(8):
                with kit.at(turn=(k + 0.5 * (j % 2)) * 45.0):
                    z = r * math.cos(math.pi / sides)
                    kit.add([(-0.07, y0, z + 0.05), (0.07, y0, z + 0.05), (0.07, y1, z + 0.05), (-0.07, y1, z + 0.05)],
                            [[0, 1, 2, 3]], [(0, y0), (0.14, y0), (0.14, y1), (0, y1)])
            if j:
                kit.use("steel", (shade * 0.84,) * 3, BELL)
                kit.turned([(r, y0 - 0.07), (r + 0.05, y0 - 0.07), (r + 0.05, y0 + 0.07)], sides)
        # The cup at the top of a lift, which the next one hooks into.
        kit.use("steel", (0.72, 0.72, 0.72), BELL)
        kit.turned([(r, high - 0.5), (r + 0.3, high - 0.45), (r + 0.3, high), (r - 0.3, high + 0.02)], sides)
        for k in range(COLUMNS):
            # Carriages with the wheels that run along the columns.
            with kit.at(turn=k * 30.0 + 15.0):
                kit.use("iron", (0.7, 0.7, 0.7))
                kit.box((-0.22, high - 0.16, r + 0.2), (0.22, high + 0.2, INNER - 0.05), 0.0, 2)
                kit.box((-0.34, high + 0.2, r - 0.2), (0.34, high + 0.34, INNER - 0.1), 0.0, 2)
    r, _, high = LIFTS[-1]
    kit.use("steel", (1.0, 1.0, 1.0), BELL)
    dome = [(r - 0.2, high), (5.4, high + 0.85), (3.4, high + 1.4), (1.2, high + 1.7), (0.0, high + 1.74)]
    kit.turned(dome, sides)
    kit.use("steel", (0.78, 0.78, 0.78), BELL)
    for k in range(12):
        for (r0, y0), (r1, y1) in zip(dome[:3], dome[1:4]):
            bar(kit, round_(k * 30.0, r0, y0 + 0.03), round_(k * 30.0, r1, y1 + 0.03), 0.14, 0.08)
    kit.turned([(0.55, high + 1.6), (0.55, high + 2.1), (0.0, high + 2.15)], 12)
    kit.use("iron", (0.8, 0.8, 0.8))
    ring = [round_(360.0 * k / 20, r - 0.35, high + 0.02) for k in range(21)]
    rail(kit, ring, 1.0, 2.2, 0.06)


def _guide_frame(kit):
    turns = [k * 30.0 + 15.0 for k in range(COLUMNS)]
    low = 1.75
    levels = (low, 10.6, 19.6, FRAME_HIGH - 0.6)
    for turn in turns:
        with kit.at(turn=turn):
            kit.use("steel", *FRAME)
            w = 0.34
            chords = [(x, z) for x in (-w, w) for z in (INNER + 0.08, OUTER - 0.08)]
            for x, z in chords:
                bar(kit, (x, low, z), (x, FRAME_HIGH, z), 0.17)
            kit.use("steel", tuple(v * 0.94 for v in FRAME[0]), FRAME[1])
            for x in (-w, w):
                lace(kit, (x, low, INNER + 0.08), (x, FRAME_HIGH, INNER + 0.08), (x, low, OUTER - 0.08),
                     (x, FRAME_HIGH, OUTER - 0.08), 10, 0.1)
            lace(kit, (-w, low, OUTER - 0.08), (-w, FRAME_HIGH, OUTER - 0.08), (w, low, OUTER - 0.08),
                 (w, FRAME_HIGH, OUTER - 0.08), 10, 0.08)
            kit.use("iron", (0.85, 0.85, 0.85))
            kit.box((-0.55, low - 0.02, INNER - 0.1), (0.55, low + 0.16, OUTER + 0.12), 0.0, 0)
            # A cast cap with a ball.
            kit.use("steel", (1.0, 1.0, 1.0), "accent")
            kit.box((-0.5, FRAME_HIGH, INNER - 0.08), (0.5, FRAME_HIGH + 0.16, OUTER + 0.08), 0.0, 0)
            with kit.at(0.0, FRAME_HIGH + 0.16, (INNER + OUTER) / 2):
                kit.turned([(0.2, 0.0), (0.1, 0.3), (0.24, 0.55), (0.2, 0.8), (0.0, 1.0)], 7)
    middle = (INNER + OUTER) / 2
    for k, turn in enumerate(turns):
        for i, y in enumerate(levels[1:]):
            a, c = round_(turn, middle, y), round_(turn + 30.0, middle, y)
            up = np.array((0.0, 0.62, 0.0))
            along = (c - a) / np.linalg.norm(c - a)
            a, c = a + along * 0.34, c - along * 0.34
            kit.use("steel", *FRAME)
            bar(kit, a, c, 0.2, 0.12)
            bar(kit, a + up, c + up, 0.2, 0.12)
            kit.use("steel", tuple(v * 0.94 for v in FRAME[0]), FRAME[1])
            lace(kit, a, c, a + up, c + up, 4, 0.08)
            # Ties across the field below.
            kit.use("iron", (0.8, 0.8, 0.8))
            down = np.array((0.0, levels[i] - y + (0.62 if i else 0.2), 0.0))
            bar(kit, a, c + down, 0.05)
            bar(kit, c, a + down, 0.05)
        if k % 2 == 0:
            # Lamps in glass around the top, and on the bell inside.
            for at in (round_(turn, OUTER + 0.2, levels[3] - 0.2), round_(turn, LIFTS[-1][0] - 0.35,
                                                                          LIFTS[-1][2] + 1.2)):
                with kit.at(*at, turn=turn):
                    kit.use("plain", (1.0, 0.93, 0.8), "lamp")
                    kit.box((-0.15, -0.2, -0.15), (0.15, 0.16, 0.15), 0.0)
    # A ladder up one column, and a gallery where it ends.
    kit.use("steel", (0.85, 0.72, 0.25))
    with kit.at(turn=turns[11]):
        climb(kit, (0.0, 0.0, OUTER + 0.3), (0.0, FRAME_HIGH + 0.1, OUTER + 0.3), step=0.7, thick=0.05)


def holder_lamps():
    out = []
    for turn in (15.0, 75.0, 135.0, 195.0, 255.0, 315.0):
        out.append((tuple(round_(turn, OUTER + 0.7, FRAME_HIGH - 1.1)), 0.35))
        out.append((tuple(round_(turn, LIFTS[-1][0] - 0.2, LIFTS[-1][2] + 1.5)), 0.3))
        out.append((tuple(round_(turn, OUTER + 1.2, 6.4)), 0.35))
    return out


# --- the crane --------------------------------------------------------------------------------

def crane(kit):
    """A crane of the docks on a tall portal: a house that turns, a jib of
    lattices with a beak, and the ropes that hold both. The jib reaches over
    positive x and a little towards the camera."""
    kit.density = 0.0
    paint = ((0.95, 0.95, 0.95), "accent")
    dull = ((0.84, 0.84, 0.84), "accent")
    gauge, base, top = 3.3, 3.5, 10.4
    for z in (-gauge, gauge):
        kit.use("concrete", (0.72, 0.7, 0.66))
        kit.box((-8.6, -0.1, z - 0.45), (8.6, 0.08, z + 0.45), 0.0, 0)
        kit.use("iron", (1.0, 0.92, 0.85))
        kit.box((-8.6, 0.08, z - 0.06), (8.6, 0.22, z + 0.06), 0.0, 0)
        for x in (-base, base):
            kit.use("steel", (0.34, 0.36, 0.38))
            kit.box((x - 1.15, 0.52, z - 0.28), (x + 1.15, 1.02, z + 0.28), 0.03, 0)
            kit.box((x - 0.35, 1.02, z - 0.34), (x + 0.35, 1.5, z + 0.34), 0.02, 1)
            for k in (-0.78, -0.26, 0.26, 0.78):
                with kit.at(x + k, 0.44, z, tilt=90):
                    kit.use("iron")
                    kit.turned([(0.0, -0.1), (0.2, -0.1), (0.25, -0.06), (0.22, 0.1), (0.0, 0.1)], 10)
    for sx in (-1, 1):
        for sz in (-1, 1):
            # Box girders that lean in towards the bridge.
            kit.use("steel", *paint)
            foot, head = np.array((sx * base, 1.4, sz * gauge)), np.array((sx * 2.5, top - 0.5, sz * 2.3))
            kit.beam(foot, head, 0.62, 0.62, 0.03)
            kit.use("steel", *dull)
            for t in (0.25, 0.5, 0.75):
                at = foot + (head - foot) * t
                kit.block(at, (0.72, 0.1, 0.72), 0.0, 0)
    kit.use("steel", *paint)
    for sz in (-1, 1):
        kit.beam((-base, 1.75, sz * gauge), (base, 1.75, sz * gauge), 0.36, 0.5, 0.02)
        for sx in (-1, 1):
            kit.beam((sx * 3.25, 2.0, sz * 3.14), (0.0, top - 0.8, sz * 2.35), 0.24, 0.24, 0.0)
    for sx in (-1, 1):
        kit.beam((sx * 2.9, 6.6, -2.7), (sx * 2.9, 6.6, 2.7), 0.34, 0.44, 0.02)
    kit.use("steel", *dull)
    kit.box((-3.1, top - 0.6, -2.9), (3.1, top, 2.9), 0.04, 0)
    kit.use("iron", (0.8, 0.8, 0.8))
    kit.box((-3.5, top, -3.3), (3.5, top + 0.1, 3.3), 0.0, 0)
    edge = top + 0.1
    kit.use("steel", (0.85, 0.72, 0.25))
    rail(kit, [(-3.4, edge, -3.2), (3.4, edge, -3.2), (3.4, edge, 3.2), (-3.4, edge, 3.2), (-3.4, edge, -3.2)],
         1.05, 1.4, 0.05)
    # Stairs in flights up the side one sees.
    flights = [((-2.6, 1.2), (1.5, 4.2)), ((1.5, 4.2), (-2.3, 7.3)), ((-2.3, 7.3), (1.6, top + 0.1))]
    for (x0, y0), (x1, y1) in flights:
        z = 3.75
        for dz in (-0.35, 0.35):
            kit.use("steel", (0.6, 0.62, 0.62))
            bar(kit, (x0, y0, z + dz), (x1, y1, z + dz), 0.06, 0.2)
            kit.use("steel", (0.85, 0.72, 0.25))
            bar(kit, (x0, y0 + 1.0, z + dz), (x1, y1 + 1.0, z + dz), 0.05)
        kit.use("iron", (0.8, 0.8, 0.8))
        for i in range(9):
            t = (i + 0.5) / 9
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            kit.box((x - 0.14, y, z - 0.33), (x + 0.14, y + 0.04, z + 0.33), 0.0, 2)
        end = x1 + (0.5 if x1 > x0 else -0.5)
        kit.box((min(x1, end) - 0.1, y1 - 0.06, z - 0.5), (max(x1, end) + 0.1, y1, z + 0.45), 0.0, 0)
        kit.use("steel", (0.85, 0.72, 0.25))
        rail(kit, [(x1, y1, z + 0.42), (end, y1, z + 0.42), (end, y1, z - 0.45)], 1.0, 1.2, 0.05)
    for s in (-1, 1):
        with kit.at(s * 1.2, top - 0.75, 3.0):
            hung_lamp(kit, 0.5, 1.3)
    # The ring it turns on.
    kit.use("iron", (0.75, 0.75, 0.75))
    with kit.at(0.0, top + 0.1, 0.0):
        kit.turned([(1.9, 0.0), (1.9, 0.5), (1.7, 0.55), (1.7, 1.0), (0.0, 1.0)], 24)
        kit.use("iron", (0.9, 0.9, 0.9))
        for k in range(24):
            with kit.at(turn=k * 15.0):
                kit.box((-0.09, 0.05, 1.88), (0.09, 0.42, 1.98), 0.0, 1)
    with kit.at(0.0, top + 1.1, 0.0, turn=-24.0):
        _house_and_jib(kit, paint, dull)


def _house_and_jib(kit, paint, dull):
    """All that turns. The jib lies over positive x."""
    kit.use("steel", *dull)
    kit.box((-4.4, 0.0, -1.9), (2.1, 0.35, 1.9), 0.03, 0)
    # The engine house: folded sheet between posts, panes under the eave.
    low, high = 0.35, 3.5
    x0, x1, half = -4.2, 0.6, 1.75
    kit.use("sheet", (0.97, 0.97, 0.97), "accent")
    kit.box((x0, low, -half), (x1, high, half), 0.0, 1)
    kit.use("steel", *dull)
    for x in (x0, -1.8, x1):
        for s in (-1, 1):
            kit.box((x - 0.09, low, s * half - 0.06), (x + 0.09, high, s * half + 0.06), 0.0, 1)
    for s in (-1, 1):
        kit.box((x0 - 0.05, low, s * half - 0.07), (x1 + 0.05, low + 0.25, s * half + 0.07), 0.0, 0)
        with kit.at(0.0, 0.0, 0.0, turn=0 if s > 0 else 180):
            for a in (x0 + 0.35, -1.45):
                h = (a, 1.9, a + 1.75, 2.9)
                if s < 0:
                    h = (-a - 1.75, 1.9, -a, 2.9)
                iron_window(kit, h, half + 0.03, 4, 2, paint=(0.9, 0.88, 0.82))
    kit.use("steel", (0.55, 0.57, 0.57))
    profile = [(-half - 0.2, high - 0.05), (-1.1, high + 0.42), (0.0, high + 0.58), (1.1, high + 0.42),
               (half + 0.2, high - 0.05)]
    kit.surface([[(x, y, z) for x in (x0 - 0.2, x1 + 0.2)] for z, y in profile[::-1]])
    for x, flip in ((x0 - 0.02, False), (x1 + 0.02, True)):
        ring = [(x, y, z) for z, y in profile]
        kit.use("sheet", (0.9, 0.9, 0.9), "accent")
        kit.add(ring, [list(range(5)) if flip else list(range(5))[::-1]],
                [(z, y) for z, y in (profile if flip else profile[::-1])])
    with kit.at(-2.9, high + 0.45, 0.0):
        kit.use("steel", (0.6, 0.62, 0.62))
        kit.turned([(0.26, 0.0), (0.26, 0.6), (0.38, 0.6), (0.36, 0.75), (0.0, 0.95)], 10)
    kit.use("concrete", (0.66, 0.65, 0.62))
    kit.box((x0 - 1.15, 0.1, -1.6), (x0 - 0.05, 2.5, 1.6), 0.05, 2)
    # The cabin hangs out at the front, all glass.
    kit.use("steel", (0.93, 0.91, 0.85))
    kit.box((0.75, -0.9, 0.9), (2.7, -0.1, 2.7), 0.04, 0)
    kit.box((0.65, 1.3, 0.8), (2.8, 1.48, 2.8), 0.03, 0)
    for x in (0.8, 2.65):
        for z in (0.95, 2.65):
            kit.box((x - 0.05, -0.1, z - 0.05), (x + 0.05, 1.3, z + 0.05), 0.0, 1)
    for turn, at in ((0, (1.725, 2.66)), (90, (2.66, 1.8)), (180, (1.725, 0.94))):
        with kit.at(at[0], 0.0, at[1], turn=turn):
            b.pane(kit, -0.88, -0.1, 0.88, 1.3, 0.0)
    # The frame that holds the jib.
    apex = np.array((-1.9, 11.6, 0.0))
    for s in (-1, 1):
        side = np.array((0.0, 0.0, 0.42 * s))
        kit.use("steel", *paint)
        a0, c0 = np.array((-3.9, high + 0.1, s * 1.35)), np.array((0.35, high + 0.1, s * 1.35))
        kit.beam(a0, apex + side, 0.3, 0.3, 0.0)
        kit.beam(c0, apex + side, 0.3, 0.3, 0.0)
        kit.use("steel", *dull)
        lace(kit, a0, apex + side, c0, apex + side, 5, 0.13)
    for t in (0.35, 0.68, 1.0):
        for foot in ((-3.9, high + 0.1, 1.35), (0.35, high + 0.1, 1.35)):
            at = np.array(foot) + (apex + (0.0, 0.0, 0.42) - foot) * t
            kit.use("steel", *dull)
            bar(kit, at, at * (1.0, 1.0, -1.0), 0.16)
    kit.use("iron", (0.8, 0.8, 0.8))
    for z in (-0.22, 0.22):
        with kit.at(apex[0], apex[1] + 0.15, z, tilt=90):
            kit.turned([(0.0, -0.06), (0.55, -0.06), (0.47, 0.0), (0.55, 0.06), (0.0, 0.06)], 16)
    # The jib, and the beak on its head.
    root, head = np.array((1.5, 1.2, 0.0)), np.array((9.0, 17.2, 0.0))
    along = (head - root) / np.linalg.norm(head - root)
    deep = np.array((-along[1], along[0], 0.0))

    def corner(t, d, s):
        k = np.interp(t, (0.0, 0.3, 1.0), (0.5, 1.0, 0.42))
        return root + (head - root) * t + deep * (0.82 * k * d) + np.array((0.0, 0.0, 0.85 * s * (1.0 - 0.52 * t)))

    bays = 11
    for d in (-1, 1):
        for s in (-1, 1):
            kit.use("steel", *paint)
            for t, u in ((0.0, 0.3), (0.3, 1.0)):
                bar(kit, corner(t, d, s), corner(u, d, s), 0.19)
    kit.use("steel", *dull)
    for i in range(bays):
        t, u = i / bays, (i + 1) / bays
        flip = 1 if i % 2 else -1
        for s in (-1, 1):
            bar(kit, corner(t, flip, s), corner(u, -flip, s), 0.1)
            bar(kit, corner(t, s, flip), corner(u, s, -flip), 0.1)
            bar(kit, corner(u, -1, s), corner(u, 1, s), 0.08)
            bar(kit, corner(u, s, -1), corner(u, s, 1), 0.08)
    tail, tip = head + (-3.1, 2.6, 0.0), head + (3.4, -0.5, 0.0)
    post = head + (-0.5, 1.9, 0.0)
    for s in (-1, 1):
        side = np.array((0.0, 0.0, 0.34 * s))
        kit.use("steel", *paint)
        for a, c in ((tail, tip), (head, tip), (head, tail)):
            bar(kit, a + side, c + side, 0.18)
        kit.use("steel", *dull)
        lace(kit, tail + side, tip + side, head + side, tip + side, 4, 0.09)
        kit.use("iron", (0.72, 0.72, 0.72))
        for a, c, thick in ((apex + (0.0, 0.6, 0.0), tail, 0.06), ((-3.6, high + 0.3, 0.0), apex, 0.06),
                            (apex + (0.3, 0.0, 0.0), corner(0.45, 1, 0), 0.2)):
            bar(kit, np.asarray(a) + side * 0.7, np.asarray(c) + side * 0.7, thick)
        bar(kit, tip + side * 0.3, (tip[0] + 0.3, 2.2, 0.1 * s), 0.05)
    kit.use("steel", *dull)
    for at in (tail, tip, head, post):
        bar(kit, at - (0.0, 0.0, 0.42), at + (0.0, 0.0, 0.42), 0.24)
    kit.use("iron", (0.8, 0.8, 0.8))
    for at in (tip, tail):
        with kit.at(*at, tilt=90):
            kit.turned([(0.0, -0.07), (0.46, -0.07), (0.38, 0.0), (0.46, 0.07), (0.0, 0.07)], 14)
    # Block and hook.
    x = tip[0] + 0.3
    kit.use("steel", (0.88, 0.7, 0.2))
    kit.box((x - 0.42, 1.1, -0.2), (x + 0.42, 2.25, 0.2), 0.06, 1)
    kit.use("iron")
    kit.tube([(x, 1.1, 0), (x, 0.7, 0), (x + 0.24, 0.5, 0), (x + 0.1, 0.16, 0), (x - 0.22, 0.3, 0)], 0.08, 6)
    # Lamps at the head and under the house.
    for at in (corner(0.97, -1, 0), corner(0.55, -1, 0)):
        with kit.at(*at):
            kit.use("plain", (1.0, 0.93, 0.8), "lamp")
            kit.box((-0.14, -0.34, -0.14), (0.14, -0.1, 0.14), 0.0)


def crane_lamps():
    return [((-1.2, 9.5, 3.5), 0.45), ((1.2, 9.5, 3.5), 0.45), ((7.0, 26.0, 2.6), 0.3), ((4.8, 19.5, 1.6), 0.3)]
