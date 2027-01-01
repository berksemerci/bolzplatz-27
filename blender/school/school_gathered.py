# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the school, its yard and the streets around it together: which thing
stands where. Imported by build.py."""
import math

import bpy
import numpy as np

import afloat
import buildings as b
import flat_homes as flats
import flat_life as life
import flat_street as street
import homes
import junk
import school_games as games
import school_house as house
import school_plan as p
import school_yard as yard
import yard as lot
from kit import Kit

## Lamps on posts on the yard, and those of the streets with the turn of
## their arms: x, z.
BALLS = [(-8.9, -23.4), (7.6, -23.4), (-15.0, -14.2), (21.8, -14.4), (-1.9, -17.2), (12.2, -14.5), (21.2, -24.6),
         (-14.9, -24.2), (-30.4, -15.0), (-29.8, -3.0), (-29.8, 11.5), (24.3, 14.2), (24.3, 1.0)]
LAMPS = [(p.EAST + p.STREET + 0.45, z, -90) for z in (-46.0, -28.0, -10.0, 8.0)]
LAMPS += [(x, p.NEAR_FRONT - 0.6, 180) for x in (-50.0, -24.0, -4.0, 16.0, 54.0)]
## Where the tree with the round bench stands, for the game to plant it.
OLD_TREE = (-5.2, -23.0)
GATE = (p.EAST - 0.15, -12.4)


def lamps():
    """Where light comes from at night: a place and how strong."""
    out = [((x, 3.5, z), 0.9) for x, z in BALLS]
    out += [((x, 2.8, p.FRONT + 0.75), 0.24) for x in house.WALL_LAMPS]
    for x, z, turn in LAMPS:
        a = math.radians(turn)
        out.append(((x + math.sin(a) * 1.15, 4.6, z + math.cos(a) * 1.15), 0.72))
    # Under the roof of the entrance, the covered way, over the mosaic.
    x = sum(p.STAIRS) / 2
    out += [((x + dx, 3.0, p.FRONT + 2.4), 0.2) for dx in (-2.0, 2.0)]
    out.append(((x, 2.9, p.FRONT - 0.9), 0.12))
    z = (p.WALKWAY[2] + p.WALKWAY[3]) / 2
    out += [((p.WALKWAY[0] + (p.WALKWAY[1] - p.WALKWAY[0]) * (i + 0.5) / 3, 2.5, z + 0.35), 0.2) for i in range(3)]
    out += [((x, p.MOSAIC[3] + 0.4, p.GABLE_FRONT + 0.85), 0.4) for x in (p.MOSAIC[0] + 1.3, p.MOSAIC[2] - 1.3)]
    # There are lessons in the evening too, for grown-ups.
    middle = sum(p.WING) / 2
    for x0, x1, y in ((*p.HIGH, p.FOOT), (p.WING[0], middle, p.FOOT + p.STOREY), (middle, p.WING[1], p.FOOT)):
        out += [((x0 + (x1 - x0) * t, y + 2.4, p.FRONT - 1.6), 0.07) for t in (0.3, 0.7)]
    return out


def _school(walls, kit):
    kit.density = 0.0
    with b.both(walls, kit, 0.0, 0.0, p.FRONT):
        house.school(walls, kit)
    house.gym(walls, kit)
    house.walkway(kit)
    # Ivy has taken a corner of the gym and the end of the classrooms.
    kit.density = 0.0
    x, z0, z1 = p.GYM[1], p.GYM[2], p.GYM[3]
    with kit.at(x, 0.0, z0 + 0.5, turn=90):
        life.ivy(kit, [(-0.1, 0.1), (-0.1, 2.0), (-0.3, 4.2), (-0.1, 6.4)], 0.5, 60)
        life.ivy(kit, [(-0.2, 2.9), (-1.6, 3.2), (-3.4, 3.1)], 0.3, 46)
    with kit.at(x, 0.0, z1 - 0.9, turn=90):
        life.ivy(kit, [(0.3, 0.1), (0.2, 1.8), (-0.2, 3.1), (-0.2, 4.6)], 0.6, 60)
    with kit.at(p.WING[0], 0.0, p.FRONT - 4.0, turn=-90):
        life.ivy(kit, [(0.0, 0.1), (0.3, 2.4), (-0.4, 4.4), (0.4, 6.4)], 0.9, 90)
        life.ivy(kit, [(0.3, 2.6), (2.0, 3.4), (3.4, 3.2)], 0.5, 60)
    # Balls that nobody fetched from the roofs, and a paper plane.
    for bx, by, bz in ((-18.6, 2.78, -26.0), (-24.9, 2.76, -26.5), (-1.3, 3.42, -27.4)):
        with kit.at(bx, by + 0.06, bz):
            junk.football(kit)
    kit.use("plain", (0.95, 0.95, 0.92))
    with kit.at(3.0, 3.42, -26.9, turn=130):
        for s in (-1, 1):
            kit.add([(0.0, 0.03, 0.22), (s * 0.14, 0.05, -0.16), (0.0, 0.0, -0.16)][::s], [[0, 1, 2]],
                    [(0, 0), (0.1, 0), (0.1, 0.1)])


def _far_yard(kit):
    """Between the cage and the school: what one sees in every match."""
    kit.density = 0.0
    x0, x1, z0, z1 = p.SAND
    # On the sand, from left to right.
    for make, x, z, turn in ((yard.swings, x0 + 3.3, z0 + 2.0, 0), (yard.cube, x0 + 9.0, z0 + 2.1, 8),
                             (yard.slide, x0 + 11.6, z0 + 5.9, 172), (yard.globe, x0 + 2.4, z0 + 5.7, 0),
                             (yard.bars, x1 - 1.9, z0 + 1.9, 90)):
        with kit.at(x, 0.0, z, turn=turn):
            make(kit)
    with kit.at(x0 + 6.3, 0.02, z1 - 1.2, turn=20):
        kit.use("plain", yard.RED)
        kit.turned([(0.07, 0.0), (0.1, 0.16), (0.085, 0.16), (0.06, 0.03), (0.0, 0.03)], 8)
    for side in (p.STAIRS[0] - 1.3, p.STAIRS[1] + 1.3):
        for z in (-21.6, -18.8, -16.0):
            with kit.at(side, 0.0, z, turn=90):
                yard.planter(kit)
    with kit.at(OLD_TREE[0], 0.0, OLD_TREE[1]):
        yard.round_bench(kit)
    with kit.at(-11.0, 0.0, -22.4, turn=-8):
        yard.beams(kit)
    for x, z, turn in ((6.9, -16.9, 4), (14.2, -23.0, 86)):
        with kit.at(x, 0.0, z, turn=turn):
            street.table_tennis(kit)
    with kit.at(10.0, 0.0, -25.2):
        yard.round_bench(kit)
    with kit.at(-29.0, 0.0, -13.9, turn=88):
        yard.gym_things(kit)
    with kit.at(p.STAIRS[1] + 0.5, p.FOOT - 0.3, p.FRONT + 1.5, turn=-4):
        yard.milk(kit)
    with kit.at(p.STAIRS[1] + 1.7, 0.0, -24.6, turn=0):
        yard.drinking(kit)
    with kit.at(p.STAIRS[0] - 2.3, 0.0, -25.2):
        yard.flag(kit)
    # Bicycles before the mosaic and by the covered way.
    with kit.at(16.6, 0.0, p.GABLE_FRONT + 0.75):
        yard.rack(kit, 12, filled=(0, 1, 2, 4, 5, 7, 8, 9, 11))
    with kit.at(-27.2, 0.0, p.WALKWAY[2] + 0.9):
        yard.rack(kit, 7, filled=(0, 2, 3, 6), seed=9)
    # The satchels of those who play, a goal of two jackets, a ball.
    for x, z, turn in ((6.2, -14.9, 10), (-14.6, -17.2, 80)):
        with kit.at(x, 0.0, z, turn=turn):
            yard.pupils_things(kit, junk.satchel)
    for x, z, tone in ((19.8, -21.9, 0), (20.5, -24.0, 1)):
        with kit.at(x, 0.0, z, turn=x * 30):
            junk.jacket(kit, yard.COATS[tone])
    for x, z in ((17.6, -22.4), (-28.2, -8.6)):
        with kit.at(x, 0.1, z):
            junk.football(kit)
    for x, z, turn in ((-9.6, -14.6, 0), (5.4, -14.4, 0), (11.9, -24.6, 0), (21.6, -18.6, -90), (-30.2, -14.6, 90)):
        with kit.at(x, 0.0, z, turn=turn):
            street.bin_(kit, (0.36, 0.5, 0.56))
    with kit.at(8.4, 0.0, -14.5, turn=184):
        afloat.bicycle(kit, (0.62, 0.68, 0.64), "own", basket=False)
    # Shrubs at the foot of the school and a climbing rose at the gym.
    z = p.FRONT + 0.65
    for x, size, tone in ((-13.0, 0.5, 0), (-11.4, 0.62, None), (-9.9, 0.46, 1), (-8.4, 0.58, None), (-7.0, 0.5, 2),
                          (-5.9, 0.42, None), (9.1, 0.5, 3), (10.4, 0.58, None), (11.5, 0.5, 0), (21.6, 0.5, None)):
        with kit.at(x, 0.0, z):
            homes.bush(kit, size, homes.ROSES[tone] if tone is not None else None, 22)
    for x, wide in ((-9.8, 6.8), (10.3, 2.8)):
        with kit.at(x, 0.02, z + 0.45):
            homes.bed(kit, wide, 0.3, 0.24, 0.7)
    yard.garden(kit, lot)
    for x, z in BALLS:
        with kit.at(x, 0.0, z):
            yard.ball_lamp(kit)


def _ends(walls, kit):
    """The ends of the cage, the wall to the street, the near side."""
    kit.density = 0.0
    x0, x1, z0, z1 = p.END_LAWN
    x = GATE[0]
    for a, c in ((p.FRONT - 11.0, GATE[1] - 2.2), (GATE[1] + 2.2, p.NEAR - 0.2)):
        yard.street_wall(walls, kit, (x, c), (x, a))
    with b.both(walls, kit, x, 0.0, GATE[1], turn=90):
        yard.gate(walls, kit)
    # A hedge behind the wall, with a gap one slips through.
    with kit.at(x1 - 0.35, 0.0, 0.0, turn=90):
        homes.hedge(kit, -z1 + 0.3, -4.2, 0.9, 0.5, 0.5)
        homes.hedge(kit, -3.0, -z0 - 0.3, 0.9, 0.5, 0.5)
    with kit.at(x0 + 2.2, 0.03, -8.4, turn=-62):
        yard.weather_house(kit)
    for z, tone in ((9.8, 2), (-4.6, 0)):
        with kit.at(x0 + 1.0, 0.0, z):
            homes.bush(kit, 0.55, homes.ROSES[tone], 22)
    # Low walls to the near street; nothing there is taller than a child.
    a0, a1, n0, _ = p.NEAR_LAWN
    for a, c in ((-31.0, -2.4), (2.4, p.EAST - 0.1)):
        yard.street_wall(walls, kit, (a, p.NEAR - 0.25), (c, p.NEAR - 0.25), rail=0.0)
    for s in (-1, 1):
        a, c = sorted((s * (a0 + 0.3), s * (a1 - 0.3)))
        with kit.at(0.0, 0.0, p.NEAR - 0.85):
            homes.hedge(kit, a, c, 0.8, 0.45, 0.7)
        with kit.at(s * 23.9, 0.0, 15.2):
            street.bin_(kit, (0.36, 0.5, 0.56))
    for px, pz, turn in ((-26.0, 14.6, 30),):
        with kit.at(px, 0.0, pz, turn=turn):
            junk.satchel(kit)
    for x, z, turn in LAMPS:
        with kit.at(x, 0.0, z, turn=turn):
            street.lamp(kit)


def _behind(kit):
    """The sports ground behind the school: goals, a hut, a board for the
    score, the hedge that ends it."""
    kit.density = 0.0
    x0, x1, z0, z1 = p.FIELD
    m = (z0 + z1) / 2
    for s in (-1, 1):
        with kit.at(s * (x1 - 7.0), 0.0, m, turn=-90 * s):
            yard.goal(kit, 5.0, 2.1)
    with kit.at(0.0, -0.05, z0 - 1.6):
        homes.hedge(kit, x0, x1, 1.7, 0.9, 1.2)
    with kit.at(-26.6, 0.0, z0 + 0.4, turn=12):
        lot.shed(kit, 3.2, 2.2, 2.1, 2.7)
    # Blocks to start from, hurdles nobody put away.
    for i in range(4):
        with kit.at(-25.0 + i * 2.6, 0.0, z1 - 1.9):
            kit.use("plain", (0.93, 0.92, 0.88))
            kit.box((-0.6, 0.72, -0.02), (0.6, 0.84, 0.02), 0.0)
            kit.use("steel", yard.STEEL)
            for s in (-0.55, 0.55):
                kit.box((s - 0.02, 0.0, -0.03), (s + 0.02, 0.72, 0.03), 0.0, 1)
                kit.box((s - 0.02, 0.0, -0.03), (s + 0.02, 0.04, 0.55), 0.0, 2)


def _town(walls, kit):
    """Terraced houses across the streets and at the end of the sports ground,
    blocks of flats further on."""
    kit.coarse = walls.coarse = True
    with b.both(walls, kit, p.SIDE_FRONT + 2.4, 0.0, 0.0, turn=-90):
        homes.row(walls, kit, -60.0, p.NEAR - 2.0, 21, near=False, density=5.0, gardens=False)
        # A hedge before each, where its garden begins.
        for i in range(14):
            with kit.at(0.0, 0.0, 2.1):
                homes.hedge(kit, -59.4 + i * 5.5, -56.2 + i * 5.5, 0.8, 0.45, 1.1)
    with b.both(walls, kit, 0.0, 0.0, p.NEAR_FRONT + 2.4, turn=180):
        homes.row(walls, kit, -32.0, 32.0, 35, near=False, flat=True, density=2.5, gardens=False)
    with b.both(walls, kit, 0.0, 0.0, p.BEHIND):
        homes.row(walls, kit, -44.0, -4.0, 47, near=False, density=3.0, gardens=False)
        flats.row(walls, kit, -2.0, 42.0, 51, 0, density=2.0, first=2, floors=(4, 5), shops_=False, ends=(-1, 1))
    with b.both(walls, kit, 0.0, 0.0, -88.0):
        flats.row(walls, kit, 44.0, p.OUTER, 59, 0, density=1.0, floors=(4, 5), ends=(-1,))
    with b.both(walls, kit, 0.0, 0.0, -84.0):
        flats.row(walls, kit, -p.OUTER, -12.0, 57, 0, density=1.0, floors=(4, 5), hidden=True)
    for x0, x1, z, turn, seed, hidden in ((-44.0, p.NEAR, p.SIDE_FRONT + 26.0, -90, 61, True),
                                          (-30.0, 34.0, -72.0, 90, 67, False)):
        x, side = (z, turn)
        with b.both(walls, kit, x, 0.0, 0.0, turn=side):
            flats.row(walls, kit, x0, x1, seed, 0, density=1.5, floors=(3, 4), shops_=False, hidden=hidden,
                      ends=(-1, 1))
    for s in (-1, 1):
        x0, x1 = sorted((s * 36.0, s * p.OUTER))
        with b.both(walls, kit, 0.0, 0.0, p.NEAR_FRONT + 1.0, turn=180):
            flats.row(walls, kit, x0, x1, 71 + s, 0, density=1.5, floors=(3, 4), shops_=False)
    with b.both(walls, kit, 12.0, 0.0, -112.0):
        b.spire(walls, kit, 34.0)


def build():
    """All kits with the set of materials each uses."""
    paving = Kit("Paving", seed=3)
    games.ground(paving)
    things = Kit("Yard", seed=7)
    games.edging(things)
    _far_yard(things)
    school_walls, school = Kit("SchoolWalls", seed=11), Kit("School", seed=13)
    school.asleep = 0.8
    _school(school_walls, school)
    end_walls, ends = Kit("EndWalls", seed=15), Kit("Ends", seed=17)
    _ends(end_walls, ends)
    _behind(ends)
    town_walls, town = Kit("TownWalls", seed=19), Kit("Town", seed=21)
    town.asleep = 0.5
    _town(town_walls, town)
    return [(paving, "ground"), (things, "things"), (school_walls, "ground"), (school, "things"),
            (end_walls, "ground"), (ends, "things"), (town_walls, "ground"), (town, "things")]


## Kits that throw no shadow in the evening, when the sun is so low that they
## would shade a pitch the match shows in the sun.
TALL = ("Town", "TownWalls", "School", "SchoolWalls")


def apart():
    """What goes on in the yard at only some of these grounds."""
    out = []
    for name, make in (("Pennants", yard.pennants), ("Chess", yard.chess)):
        kit = Kit(name, seed=31)
        make(kit)
        out.append(kit)
    return out


def stand_ins():
    """What throws light without being part of the yard: the pitch."""
    mesh = bpy.data.meshes.new("pitch")
    x, z = p.CAGE_X, p.CAGE_Z
    mesh.from_pydata([(-x, -z, 0.0), (x, -z, 0.0), (x, z, 0.0), (-x, z, 0.0)], [], [(0, 1, 2, 3)])
    layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
    layer.data.foreach_set("color", [0.22, 0.16, 0.09, 1.0])
    thing = bpy.data.objects.new("pitch", mesh)
    bpy.context.scene.collection.objects.link(thing)
    return [thing]


def tufts():
    """Where grass and flowers grow, for the game: x and z in centimetres, a
    turn in degrees, a size and a tone in percent."""
    rng = np.random.default_rng(91)
    found = {"Grass": [], "Tall": [], "Weed": [], "Dandelion": [], "Daisy": []}

    def put(kind, x, z, low=70, high=120):
        found[kind].append([round(x * 100), round(z * 100), int(rng.integers(0, 360)), int(rng.integers(low, high)),
                            int(rng.integers(0, 100))])

    x0, x1, z0, z1 = p.END_LAWN
    a0, a1, n0, _ = p.NEAR_LAWN
    gx0, gx1, gz0, _ = p.GARDEN
    lawns = [(x0, x1 - 0.7, z0, z1), (a0, a1, n0, p.NEAR - 1.1), (-a1, -a0, n0, p.NEAR - 1.1),
             (p.LIT[0], p.WALKWAY[1], p.FRONT, p.WALKWAY[2]), (gx0, gx1, p.FRONT, gz0),
             (p.LIT[0], p.WING[0], p.LIT[2], p.FRONT)]
    for k, (x0, x1, z0, z1) in enumerate(lawns):
        area = (x1 - x0) * (z1 - z0)
        for _ in range(round(area * (2.1 if k < 3 else 1.1))):
            put("Grass", rng.uniform(x0 + 0.1, x1 - 0.1), rng.uniform(z0 + 0.1, z1 - 0.1), 50, 95)
        for _ in range(round((x1 - x0) * 2.2)):
            put("Grass", rng.uniform(x0 + 0.1, x1 - 0.1), (z0 if rng.random() < 0.4 else z1) + rng.uniform(-0.14, 0.04),
                75, 125)
        for kind, share in (("Daisy", 0.42), ("Dandelion", 0.16)):
            for _ in range(round(area * share * (1.0 if k < 3 else 0.5))):
                put(kind, rng.uniform(x0 + 0.2, x1 - 0.2), rng.uniform(z0 + 0.2, z1 - 0.2))
    # Weeds in the joints of the concrete, along the sand and the walls.
    for _ in range(20):
        put("Weed", rng.uniform(-30.5, -15.0), p.SAND[2] + rng.uniform(-0.25, -0.08), 45, 90)
    for _ in range(22):
        put("Weed", rng.uniform(5.0, 21.5), p.GABLE_FRONT + rng.uniform(0.35, 0.5), 45, 90)
    for _ in range(26):
        put("Tall", p.EAST - 0.45 + rng.uniform(-0.1, 0.1), rng.uniform(-29.0, 18.0), 45, 90)
    for _ in range(24):
        put("Tall", rng.uniform(p.GARDEN[0] + 0.2, p.GARDEN[1] - 0.2), p.GARDEN[2] + rng.uniform(-0.3, 0.1), 60, 110)
    return found
