# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the empty lot together: which thing stands where. Imported by build.py."""
import math

import bpy
import numpy as np

import backs
import buildings as b
import cargo
import growth
import junk
import layout as l
import quay
import yard
from kit import Kit

## Lamps beside back doors, found while the houses are built.
_doors = []


def height(x, z):
    """The ground: flat under the pitch, with gentle humps around it. It never
    lies lower than `layout.GROUND`, and things stand at 0."""
    out = math.hypot(max(abs(x) - l.PITCH_X, 0.0), max(abs(z) - l.PITCH_Z, 0.0))
    t = min(max(out - 0.4, 0.0) / 3.0, 1.0)
    t = t * t * (3.0 - 2.0 * t)
    humps = 0.5 * math.sin(x * 0.61 + z * 0.37) + 0.3 * math.sin(x * 0.23 - z * 0.9) \
        + 0.35 * math.sin(x * 1.3 + z * 1.1)
    return l.GROUND + t * (0.035 + 0.022 * humps)


def ground(kit):
    """The ground between the camera and the houses, in one piece."""
    x0, z0, wide, deep = l.MAP
    kit.use("plaster", (0.52, 0.45, 0.33))
    with kit.light(11.0):
        _sheet(kit, x0, x0 + wide, z0, z0 + deep, 2.0, height)
    with kit.light(0.7):
        x1, z1 = x0 + wide, z0 + deep
        for box in ((x1, l.REACH, z0, z1), (-l.REACH, x0, z0, z1), (-l.REACH, l.REACH, -l.REACH, z0),
                    (-l.REACH, l.REACH, z1, 90.0)):
            _sheet(kit, *box, 12.0, lambda x, z: 0.0)
    with kit.light(0.15):
        for box in ((-430, 430, -430, -l.REACH), (-430, 430, 90, 430), (-430, -l.REACH, -l.REACH, 90),
                    (l.REACH, 430, -l.REACH, 90)):
            _sheet(kit, *box, 60.0, lambda x, z: -0.04)


def _sheet(kit, x0, x1, z0, z1, cell, high):
    nx, nz = max(1, round((x1 - x0) / cell)), max(1, round((z1 - z0) / cell))
    points = [(x, high(x, z), z) for z in np.linspace(z1, z0, nz + 1) for x in np.linspace(x0, x1, nx + 1)]
    faces, uv, light = [], [], []
    for i in range(nz):
        for j in range(nx):
            a = i * (nx + 1) + j
            ring = [a, a + 1, a + nx + 2, a + nx + 1]
            faces.append(ring)
            uv.extend((points[k][0], -points[k][2]) for k in ring)
            light.extend((points[k][0] - x0, z1 - points[k][2]) for k in ring)
    kit.add(points, faces, uv, light, [0] * len(faces), [(x1 - x0, z1 - z0)])


def _streets(walls):
    """Asphalt, kerbs and pavements of the two streets."""
    sx0, sx1 = l.STREET
    nz0, nz1 = l.NEAR_STREET
    with walls.light(3.0):
        for x0, x1, z0, z1 in ((-110.0, 110.0, nz0, nz1), (sx0, sx1, -44.0, nz0)):
            walls.use("asphalt")
            _sheet(walls, x0, x1, z0, z1, 6.0, lambda x, z: 0.045)
    with walls.light(1.2):
        _sheet(walls, sx0, sx1, -200.0, -44.0, 12.0, lambda x, z: 0.045)
        _sheet(walls, -110.0, 110.0, nz1 + 0.15, nz1 + 3.0, 6.0, lambda x, z: 0.12)
    with walls.light(2.0):
        walls.use("setts", (0.95, 0.93, 0.9))
        for x0, x1, z0, z1 in ((sx1 + 0.15, sx1 + 2.6, -200.0, nz0 - 0.15), (sx0 - 2.3, sx0 - 0.15, -200.0, -44.5)):
            _sheet(walls, x0, x1, z0, z1, 12.0, lambda x, z: 0.12)
    with walls.light(0.0):
        walls.use("granite", (0.92, 0.92, 0.9))
        for x, z0, z1 in ((sx0 - 0.08, -200.0, nz0 - 0.1), (sx1 + 0.08, -200.0, nz0 - 0.1)):
            for a, c in _pieces(z0, z1, 12.0):
                walls.box((x - 0.09, -0.1, a), (x + 0.09, 0.13, c), 0.0, 2)
        for x0, x1 in ((-110.0, sx0 - 0.1), (sx1 + 0.1, 110.0)):
            for a, c in _pieces(x0, x1, 9.0):
                walls.box((a, -0.1, nz0 - 0.18), (c, 0.13, nz0), 0.0, 0)
        for a, c in _pieces(-110.0, 110.0, 9.0):
            walls.box((a, -0.1, nz1), (c, 0.13, nz1 + 0.18), 0.0, 0)


def _pieces(a, b_, long):
    count = max(1, round((b_ - a) / long))
    edges = np.linspace(a, b_, count + 1)
    return list(zip(edges, edges[1:]))


def _houses(walls, kit):
    """The backs of a terrace, with a gap where the old tree stands."""
    _doors.clear()
    white, sand = (0.86, 0.84, 0.78), (0.78, 0.65, 0.47)
    row = [(-29.6, 7.8, "wall", (0.95, 1.0, 1.0), 1), (-21.8, 7.8, "own", (0.74, 0.52, 0.36), -1),
           (-14.0, 7.6, "wall_2", (1, 1, 1), 1), (4.4, 8.0, "own", sand, 1),
           (12.4, 8.2, "wall", (1.0, 1.0, 1.0), -1)]
    for i, (x, wide, by, paint, side) in enumerate(row):
        with b.both(walls, kit, x + wide / 2, 0.0, l.HOUSES):
            door = backs.terrace_house(walls, kit, wide, 60 + i, by, paint, side)
            if i % 2 == 0:
                at = door + (0.72 if door < 0 else -0.72)
                with kit.at(at, 2.42, 0.02), kit.light(0.0):
                    b.wall_lamp(kit)
                _doors.append(((x + wide / 2 + at, 2.25, l.HOUSES + 0.5), 1.0))
    for x, turn, by, paint in ((-29.6, -90, "wall", (0.95, 1.0, 1.0)), (-6.4, 90, "wall_2", (1, 1, 1)),
                               (4.4, -90, "own", sand), (20.6, 90, "wall", (1.0, 1.0, 1.0))):
        with walls.at(0.0, 0.0, l.HOUSES):
            backs.row_end(walls, x, 5.5, 9.0, turn, by, paint)
    for x in (-21.8, -14.0, 12.4, -6.9, 4.9):
        backs.chimney(walls, kit, x, l.HOUSES - 4.5, 9.6)
    x0, x1, z = l.GABLE
    with b.both(walls, kit, (x0 + x1) / 2, 0.0, z):
        backs.gable_wall(walls, kit, x1 - x0)
    left, count, wide, z = l.GARAGES
    with b.both(walls, kit, left, 0.0, z):
        backs.garages(walls, kit, count, wide)


def _yards(walls, kit):
    """The gardens with their fences, and what stands in them."""
    put, z = kit.at, l.FENCE
    # The fence towards the lot, another one for every garden.
    with put(0.0, 0.0, z):
        yard.boards(kit, -29.8, -27.0, 1.72, gaps=(-28.1,), lean=0.02)
        yard.garden_gate(kit, -26.4, 0.95, 1.55)
        yard.boards(kit, -25.8, -21.9, 1.72, gaps=(-23.4,), lean=0.02)
        yard.pickets(kit, -21.7, -14.1, 1.1, gaps=(-17.6, -17.45))
        yard.sheets(kit, -13.9, -6.4, 1.75, [(0.62, 0.65, 0.6), (0.72, 0.66, 0.55), (0.66, 0.5, 0.38),
                                              (0.58, 0.6, 0.6)])
        yard.boards(kit, 4.5, 9.4, 1.6, yard.OCHRE)
        yard.garden_gate(kit, 10.0, 0.95, 1.5, yard.CREAM, "own", open_=38.0)
        yard.boards(kit, 10.6, 12.3, 1.6, yard.OCHRE)
        yard.wires(kit, 12.5, 20.4, 1.25)
        yard.boards(kit, 20.6, 22.4, 1.8, yard.TAR)
    # Between the gardens.
    for x, z0, z1, high, paint in ((-29.7, -25.7, -39.9, 1.7, yard.SILVER), (-21.8, -25.7, -39.9, 1.5, yard.OCHRE),
                                   (-14.0, -25.7, -39.9, 1.55, yard.SILVER), (-6.45, -25.7, -39.9, 1.6, yard.TAR),
                                   (4.4, -25.7, -39.9, 1.55, yard.OCHRE), (12.4, -25.7, -39.9, 1.35, yard.CREAM),
                                   (20.6, -25.7, -39.9, 1.6, yard.TAR)):
        with put(x, 0.0, 0.0, turn=90):
            yard.boards(kit, -z0, -z1, high, paint, wide=0.19)
    # The wall behind the old tree.
    with b.both(walls, kit, 0.0, 0.0, l.NOOK[2] - 2.6):
        yard.low_wall(walls, kit, -6.3, 4.3, 1.35)
        # Somebody has chalked a goal on it.
        kit.use("plaster", (0.9, 0.9, 0.87))
        with kit.light(0.0):
            for x0, y0, x1, y1 in ((-5.7, 0.0, -5.64, 1.14), (-2.86, 0.0, -2.8, 1.14), (-5.7, 1.08, -2.8, 1.14)):
                kit.box((x0, y0, 0.0), (x1, y1, 0.012), 0.0, 0)

    # First garden: vegetables, a grey shed, rabbits.
    with put(-28.1, 0.0, -34.6, turn=8):
        yard.shed(kit, 2.3, 1.9, paint=yard.SILVER)
    with put(-23.2, 0.0, -35.6, turn=-6):
        yard.hutch(kit)
    with put(-27.2, 0.0, -28.3):
        yard.wigwam(kit)
    with put(-27.2, 0.0, -29.9):
        yard.wigwam(kit, 1.8)
    # Second: the shed of the cat, washing.
    with put(-20.1, 0.0, -28.3, turn=4):
        yard.shed(kit, 2.5, 2.0, 1.95, 2.55, paint=yard.TAR, door=-0.45, window=0.55, door_paint=yard.SAGE)
        with put(0.0, 2.53, -0.25, turn=14):
            junk.cat(kit)
    white, cream = (0.93, 0.92, 0.88), (0.89, 0.84, 0.72)
    yard.washing(kit, -18.2, -14.6, -32.6, [("sheet", 0.28, white), ("towel", 0.63, (0.76, 0.7, 0.48)),
                                            ("shirt", 0.85, cream)])
    # Third: corrugated sheets, a compost heap.
    with put(-8.4, 0.0, -33.8, turn=-5):
        yard.shed(kit, 2.8, 2.0, 1.95, 2.25, paint=(0.7, 0.68, 0.6), ridge_along="x", window=0.5)
    with put(-13.0, 0.0, -34.4, turn=6):
        yard.compost(kit)
    with put(-10.4, 0.0, -28.2):
        yard.wigwam(kit)
    with put(-6.9, 0.0, -31.2):
        cargo.barrel(kit)
    # Fourth: a painted shed, washing.
    with put(10.6, 0.0, -34.6, turn=-7):
        yard.shed(kit, 2.6, 2.1, 1.9, 2.5, paint=(1.0, 1.0, 1.0), by="accent", window=0.55, door_paint=yard.CREAM)
    with put(9.0, 0.0, -34.9, turn=-7, tilt=-13):
        yard.ladder(kit)
    yard.washing(kit, 5.1, 8.6, -34.2, [("small", 0.14, (0.8, 0.7, 0.42)), ("small", 0.3, white),
                                       ("trousers", 0.5, (0.5, 0.48, 0.42)), ("towel", 0.76, (0.62, 0.69, 0.56))])
    # Fifth: a greenhouse and pots.
    with put(14.4, 0.0, -28.4):
        yard.greenhouse(kit)
    for i, (x, z_, h) in enumerate(((16.0, -28.1, 0.34), (16.4, -28.5, 0.28), (16.1, -29.2, 0.4), (13.0, -39.2, 0.36),
                                    (17.9, -39.2, 0.4), (7.0, -39.1, 0.36), (-15.0, -39.1, 0.4), (-24.7, -39.2, 0.34))):
        with put(x, 0.0, z_):
            yard.pot(kit, h)
    with put(17.8, 0.0, -34.8, turn=6):
        yard.shed(kit, 2.1, 1.7, 1.8, 2.25, paint=yard.SAGE, window=None, door=0.0)
    with put(19.9, 0.0, -30.6):
        cargo.barrel(kit, 0.9)

    # The story of the place: a sofa under the tree, a bicycle, more.
    with put(1.7, 0.0, -28.5, turn=-14):
        junk.sofa(kit)
    with put(-3.8, 0.0, -27.6, turn=30):
        junk.crates(kit)
    with put(7.0, 0.0, z + 0.34, turn=3, tilt=-9):
        junk.bicycle(kit)
    with put(-24.7, 0.0, z + 0.5, turn=12):
        cargo.pallets(kit, 3)
    with put(-9.3, 0.0, z + 0.36, tilt=-22):
        with put(0.0, 0.31, 0.0, tilt=90):
            junk.tyre(kit)
    with put(18.9, 0.0, z + 0.5, turn=-8):
        cargo.barrel(kit, 0.85)
    with put(23.4, 0.0, l.GABLE[2] + 0.7, turn=10):
        junk.bricks(kit, 60, 1.1, 0.55)
    with put(34.3, 0.0, l.GABLE[2] + 0.55, turn=-20):
        cargo.pallets(kit, 4)
    kit.density = 0.0
    for x, z_, turn in l.LAMPS:
        with put(x, 0.0, z_, turn=turn):
            quay.lamp(kit)


def _clutter(kit):
    """Loose things inside the ring, for a later stage to clear away."""
    put = kit.at
    kit.density = 0.0
    with put(-27.8, 0.0, -17.2, turn=20):
        junk.bricks(kit, 34, 0.75, 0.3)
    with put(26.6, 0.0, -14.6):
        junk.bricks(kit, 9, 0.6, 0.08)
    with put(-16.6, 0.0, -16.6, turn=24):
        junk.ramp(kit)
    with put(-10.6, 0.05, -16.3, turn=-35, tilt=86):
        junk.bicycle(kit, (0.62, 0.52, 0.3))
    # Where the children leave their things.
    for x, z, turn, paint, flap in ((9.0, -15.0, 20, (0.6, 0.42, 0.27), (0.5, 0.34, 0.22)),
                                    (9.9, -15.35, -50, (0.45, 0.5, 0.36), (0.37, 0.41, 0.3)),
                                    (10.5, -14.8, 100, (0.67, 0.56, 0.36), (0.55, 0.45, 0.3))):
        with put(x, 0.0, z, turn=turn):
            junk.satchel(kit, paint, flap)
    with put(11.5, 0.0, -15.2, turn=40):
        junk.jacket(kit, (0.66, 0.6, 0.46))
    with put(-7.6, 0.0, -15.0, turn=-70):
        junk.jacket(kit, (0.45, 0.5, 0.4))
    with put(8.0, 0.13, -15.2, turn=30):
        junk.football(kit)
    with put(16.6, 0.0, -17.4, turn=-9):
        junk.log(kit)
    with put(19.2, 0.0, -16.9, turn=60):
        junk.spool(kit)
    with put(-22.0, 0.0, -17.6, turn=-15):
        cargo.pallet(kit)
    with put(25.6, 0.0, -9.2):
        junk.tyre(kit)
    with put(25.7, 0.19, -9.1):
        junk.tyre(kit, 0.29)
    with put(-25.8, 0.0, -9.6):
        junk.tyre(kit)
    with put(-25.2, 0.0, -10.4, turn=30):
        junk.bucket(kit)
    with put(26.4, 0.0, 4.4, turn=80):
        junk.crates(kit)
    with put(-26.2, 0.0, 9.6, turn=70):
        junk.bricks(kit, 12, 0.6, 0.1)
    with put(-14.4, 0.0, 17.6):
        junk.tyre(kit)


def _street_houses(walls, kit):
    """Rows of houses along both streets, past the garages and further back."""
    rows = [(-72.0, 34.6, 180, 146.0, 1.6), (49.2, -146.0, -90, 170.0, 2.4), (36.4, -47.0, 90, 120.0, 1.6),
            (-62.0, 24.0, 90, 92.0, 2.4), (-58.0, -68.0, 0, 88.0, 1.2), (-84.0, -96.0, 0, 112.0, 0.6),
            (62.0, -88.0, 0, 60.0, 0.6)]
    number = 0
    for x, z, turn, long, density in rows:
        a = math.radians(turn)
        along = np.array((math.cos(a), -math.sin(a)))
        # Seen from its front a row runs from left to right.
        done = 0.0
        rng = np.random.default_rng(int(abs(x * 7 + z)))
        while done < long - 7.0:
            wide = float(rng.uniform(7.6, 10.4))
            gap = 5.0 if rng.random() < 0.12 else 0.0
            storeys = 3 if rng.random() < 0.22 else 2
            if turn == 180:
                at = np.array((x + long, z)) + along * (done + wide / 2)
            else:
                at = np.array((x, z)) + along * (done + wide / 2)
            done += wide + gap
            number += 1
            # The street on the right goes on behind the near one.
            if turn == 180 and l.STREET[0] - 4 < at[0] < l.STREET[1] + 4:
                continue
            with b.both(walls, kit, at[0], 0.0, at[1], turn=turn):
                backs.street_house(walls, kit, wide, storeys, 300 + number, density,
                                   near=turn == -90 and -62.0 < at[1])


def _far(walls, kit):
    """What one sees between and above the houses, a long way off."""
    with b.both(walls, kit, 43.5, 0.0, -186.0):
        b.spire(walls, kit, 34.0)
    with b.both(walls, kit, 43.5, 0.0, -194.0):
        walls.density = 1.0
        b.wall(walls, -7.0, 7.0, 0.0, 9.0, gable=7.0, paint=(0.7, 0.66, 0.6))
    _street_houses(walls, kit)
    kit.density = 0.0
    for x, z, high, r in ((-46.0, -165.0, 34.0, 1.5), (-52.0, -172.0, 28.0, 1.3), (88.0, -150.0, 30.0, 1.4)):
        kit.use("plaster", (0.66, 0.5, 0.43))
        with kit.at(x, 0.0, z):
            kit.turned([(r, 0.0), (r * 0.66, high), (r * 0.8, high + 0.2), (r * 0.8, high + 1.2), (0.0, high + 1.2)], 12)


def build():
    """All kits with the set of materials each uses."""
    soil = Kit("Ground", seed=3)
    ground(soil)
    walls, houses = Kit("BacksWalls", seed=11), Kit("Backs", seed=13)
    _houses(walls, houses)
    garden = Kit("Gardens", seed=17)
    _yards(walls, garden)
    _streets(walls)
    clutter = Kit("Clutter", seed=19)
    _clutter(clutter)
    far_walls, far = Kit("FarWalls", seed=21), Kit("Far", seed=23)
    far_walls.coarse = far.coarse = True
    _far(far_walls, far)
    return [(soil, "things"), (walls, "ground"), (houses, "things"), (garden, "things"),
            (clutter, "things"), (far_walls, "ground"), (far, "things")]


## Things that throw no shadow in the evening, see bake.py.
TALL = ()


def lamps():
    return l.lamps() + _doors


def growing():
    """The old tree: its wood and its leaves."""
    wood, leaves = Kit("OldTreeWood", seed=41), Kit("OldTreeLeaves", seed=43)
    growth.old_tree(wood, leaves)
    return [(wood, leaves)]


def tufts():
    made = []
    for i, (name, make) in enumerate(growth.TUFTS.items()):
        kit = Kit(name, seed=51 + i)
        make(kit)
        made.append(kit)
    return made
