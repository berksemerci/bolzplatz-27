# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the underpass together: where each thing stands, where its lamps hang
and where grass grows. Imported by build.py."""
import math

import bpy
import numpy as np

import afloat
import cargo
import depot_yard
import homes
import junk
import underpass_behind as behind
import underpass_bridge as bridge
import underpass_ground as ground
import underpass_life as life
import underpass_murals as murals
import underpass_plan as p
from kit import Kit
from underpass_glow import COLD, ORANGE, WARM

NEAR, FAR = p.ROWS
## Tubes below the deck: x, z.
TUBES = [(x, z) for x in (-36.0, -24.0, -12.0, 0.0, 12.0, 24.0, 36.0) for z in (-24.25, -30.2)]
## Lamps on masts: x, z, which way their arms reach.
POSTS = [(-30.4, -9.0, -90), (-30.4, 7.0, -90), (30.4, -9.0, 90), (30.4, 7.0, 90), (-25.4, 27.9, 180),
         (25.4, 27.9, 180),
         (0.0, 29.6, 180), (-48.0, 27.9, 180), (48.0, 27.9, 180)]
## The same behind the bridge, where the bank begins: x, z.
BACK_POSTS = [(27.4, -36.4), (-30.5, -36.6), (38.8, -36.6)]
## The stand, the nook with the sofa, the slab to skate on.
STAND = (-12.4, -27.0)
NOOK = (-22.4, -24.4)
SLAB = (-4.9, 5.0, -30.2, -22.0)
## The strings of bulbs at the stand, from one place to another.
STRINGS = [((-14.5, 2.95, -26.95), (-17.0, 3.7, -21.0)), ((-10.3, 2.95, -26.95), (-7.0, 3.7, -21.0)),
           ((-17.0, 3.7, -21.0), (-7.0, 3.7, -21.0))]


def lamps():
    """Where light comes from at night: a place, how strong, its colour, and
    what it is turned to."""
    out = [((x, 6.0, z), 0.6, COLD) for x, z in TUBES]
    for x in p.PIERS:
        if abs(x) < 50:
            out += [((x, 4.8, NEAR + 1.7), 0.22, ORANGE), ((x, 4.8, NEAR + 1.75), 0.8, ORANGE, (x, 0.0, NEAR + 3.1))]
    for x, z, turn in POSTS:
        a = math.radians(turn)
        out.append(((x + math.sin(a) * 1.1, 5.6, z + math.cos(a) * 1.1), 0.4, WARM))
    # The pictures have lamps of their own.
    for x in (-3.2, 0.0, 3.2, -15.0, -9.4, -46.0, -50.0, 46.0, 50.0):
        out.append(((x, 5.1, p.WALL + 1.5), 0.1, WARM, (x, 1.6, p.WALL)))
    x, z = STAND
    out += [((x - 0.7, 2.5, z - 1.1), 0.13, WARM), ((x + 0.7, 2.5, z - 1.1), 0.13, WARM),
            ((x, 2.2, z + 0.7), 0.06, WARM)]
    for (ax, ay, az), (cx, cy, cz) in STRINGS:
        out += [((ax + (cx - ax) * t, ay + (cy - ay) * t - 0.6, az + (cz - az) * t), 0.03, WARM) for t in (0.3, 0.7)]
    out += [((9.45, 3.7, p.WALL - 2.9), 0.4, COLD), ((15.05, 3.7, p.WALL - 2.9), 0.4, COLD),
            ((9.1, 3.3, p.WALL - 0.9), 0.2, COLD)]
    out += [((16.6, 2.9, p.WALL + 0.5), 0.07, WARM), ((-27.0, 3.55, p.WALL + 0.6), 0.1, WARM),
            ((-21.0, 3.55, p.WALL + 0.6), 0.1, WARM)]
    out += [((x, 5.6, z + 1.1), 0.4, WARM) for x, z in BACK_POSTS]
    out += [((x, 6.2, -42.6), 0.2, WARM, (x, 3.9, -46.0)) for x in (-12.0, 2.0, 16.0, 30.0)]
    for x in (-34.6, 34.6):
        out += [((x, 2.6, p.BANK[0] - 2.4), 0.16, COLD), ((x, 2.6, p.BANK[0] - 7.4), 0.16, COLD)]
    return out


def more_light():
    """What shines before it is dark, for depot_dusk. Below the bridge the
    lamps are on all day."""
    return {"evening": (lamps(), 0.75, 1.0), "day": ([q for q in lamps() if q[0][2] < p.FRONT], 1.0, 0.045, 0.16)}


# --- below the bridge -------------------------------------------------------------------------

def _piers(kit):
    for i, x in enumerate(p.PIERS):
        n = i - 6
        for row, z in enumerate((NEAR, FAR)):
            paints = bridge.NEAR_PAINT if row == 0 else bridge.FAR_PAINT
            with kit.at(x, 0.0, z):
                bridge.pier(kit, paints.get(n), 600 + i * 7 + row)
    kit.density = 0.0
    for x in p.PIERS:
        if abs(x) < 50:
            with kit.at(x, 4.75, NEAR + p.PIER[1]):
                bridge.sodium(kit)
    bridge.below(kit, -60.0, 60.0)
    for x in p.PIERS:
        with kit.at(x, 0.0, 0.0):
            bridge.head(kit)
    for x, side in ((-18.0, 1), (6.0, 1), (30.0, -1), (-42.0, 1)):
        bridge.drains(kit, x, side)


def _walls(kit):
    """What closes the bridge at its back, span by span."""
    with kit.at(0.0, 0.0, p.WALL):
        life.plain_wall(kit, -6.0, 6.0, 4.6)
        with kit.at(-5.4, 0.1, 0.0):
            murals.whale().lay(kit, density=15.0)
        life.plain_wall(kit, -18.0, -6.35, 4.3, paint=bridge.WORN)
        with kit.at(-17.4, 0.05, 0.0):
            murals.fox().lay(kit, density=15.0)
        life.garages(kit, -30.0, -18.35, 4.1, 21)
        life.workshop(kit, 6.35, 18.0, 4.7)
        behind.railings(kit, 18.3, 30.0, 2.0, (23.4, 26.4))
        life.plain_wall(kit, -60.0, -41.6, 4.0)
        with kit.at(-52.6, 0.05, 0.0):
            murals.octopus(10.0, 3.9).lay(kit, density=8.0)
        life.plain_wall(kit, 41.6, 60.0, 4.0)
        with kit.at(42.4, 0.05, 0.0):
            murals.swirl(10.0, 3.8).lay(kit, density=8.0)
        with kit.at(0.0, 3.9, 0.0):
            for x in (-3.2, 0.0, 3.2, -15.0, -9.4):
                _spot(kit, x)
        for x, y in ((-27.0, 3.62), (-21.0, 3.62), (16.55, 2.86)):
            with kit.at(x, y, 0.0):
                _wall_light(kit)


def _spot(kit, x):
    """A lamp on an arm over a picture."""
    kit.density = 0.0
    kit.use("steel", life.STEEL)
    kit.tube([(x, 0.9, -0.1), (x, 1.25, 0.1), (x, 1.3, 1.4)], 0.022, 5)
    with kit.at(x, 1.27, 1.45, tilt=128):
        kit.turned([(0.03, -0.14), (0.09, -0.06), (0.1, 0.06)], 9)
        kit.use("plain", (1.0, 0.86, 0.6), "lamp")
        kit.disc(0.092, 0.05, 9)


def _wall_light(kit):
    kit.density = 0.0
    kit.use("steel", life.STEEL)
    kit.box((-0.24, -0.05, 0.0), (0.24, 0.1, 0.2), 0.015, 0)
    kit.use("plain", (1.0, 0.86, 0.6), "lamp")
    kit.box((-0.2, -0.08, 0.04), (0.2, -0.05, 0.18), 0.0, 0)


def _stand(kit):
    with kit.at(STAND[0], 0.0, STAND[1]):
        life.stand(kit)


def _below(kit):
    """All that somebody has put there."""
    life.skate_spot(kit, *SLAB)
    for a, c in STRINGS:
        life.lights_on_a_string(kit, a, c)
    for x in (-17.0, -7.0):
        kit.density = 0.0
        kit.use("steel", life.STEEL)
        kit.box((x - 0.05, 3.6, -21.3), (x + 0.05, 3.72, -20.9), 0.0)
    for x, z in ((-15.6, -24.2), (-9.3, -24.6)):
        with kit.at(x, 0.0, z):
            life.high_table(kit)
    with kit.at(NOOK[0], 0.0, NOOK[1], turn=8):
        life.nook(kit)
    for i, (x, z, turn) in enumerate(((-16.9, -30.0, 90), (19.3, -31.9, 4), (20.9, -31.8, -6))):
        with kit.at(x, 0.0, z, turn=turn):
            life.container(kit, [(0.34, 0.42, 0.37), (0.3, 0.38, 0.45), (0.34, 0.42, 0.37)][i])
    for x, z in ((22.0, -32.2), (22.4, -31.7), (22.5, -32.4), (-16.2, -31.4)):
        with kit.at(x, 0.0, z, turn=kit.between(0, 360)):
            life.bag(kit)
    for x, z, turn in ((6.9, -32.3, 0), (12.4, -32.5, 8), (17.3, -32.0, -12)):
        with kit.at(x, 0.0, z, turn=turn):
            cargo.drum(kit, (0.5, 0.36, 0.28) if x > 15 else (0.34, 0.42, 0.46))
    for i, (x, z) in enumerate(((12.4, -31.6), (12.9, -32.2))):
        for k in range(3 - i):
            with kit.at(x, 0.1 + k * 0.2, z):
                junk.tyre(kit, 0.31)
    with kit.at(15.2, 0.0, -32.2, turn=4):
        cargo.pallets(kit, 4)
    with kit.at(8.1, 0.0, -18.0, turn=-24, roll=0):
        life.trolley(kit)


def _deck(kit):
    bridge.deck(kit, -60.0, 60.0)
    for x, z in TUBES:
        with kit.at(x, p.LOW + 0.02, z):
            bridge.tube_case(kit)
    kit.coarse = True
    for s in (-1, 1):
        x0, x1 = sorted((s * 60.0, s * 60.0 + s * 12.0 * 22))
        bridge.below(kit, x0, x1, False)
        bridge.deck(kit, x0, x1, False)
        for k in range(8):
            x = s * (66.0 + 12.0 * k)
            for z in p.ROWS:
                with kit.at(x, 0.0, z):
                    bridge.pier(kit, None, 1, False)
            with kit.at(x, 0.0, 0.0):
                bridge.head(kit, False)
    kit.coarse = False


def _shining(kit):
    """The tubes, which are on all day."""
    for x, z in TUBES:
        with kit.at(x, p.LOW + 0.02, z):
            bridge.tubes(kit)
    for x in (-34.6, 34.6):
        for z in (-2.5, -7.5):
            with kit.at(x, 3.12, p.BANK[0] + 0.1 + z):
                bridge.tubes(kit, 1.8)
    for x in (9.45, 15.05):
        with kit.at(x, 4.2, p.WALL - 2.9):
            bridge.tubes(kit, 2.6)


# --- around the cage ----------------------------------------------------------------------------

def _strip(kit):
    """Between the bridge and the cage, at its ends and behind the camera."""
    ground.edges(kit)
    ground.lines(kit)
    for x in np.arange(-22.8, 23.0, 2.4):
        if abs(abs(x) - 6.0) > 0.4:
            with kit.at(float(x), 0.0, -18.1):
                life.bollard(kit)
    for i, (x, z, turn) in enumerate(((13.4, -16.9, 2), (16.0, -16.8, -3), (-20.4, -16.8, 3), (-28.4, -16.2, 62),
                                      (28.6, -15.8, -70))):
        with kit.at(x, 0.0, z, turn=turn):
            life.jersey(kit, (2, 4, 1, 3, 5)[i])
    for x in (-12.0, 9.2):
        with kit.at(x, 0.0, -16.7):
            life.planter(kit)
    with kit.at(20.4, 0.0, -16.3):
        depot_yard.bicycle_stand(kit, 5)
    for x, tone in ((19.75, (0.2, 0.34, 0.36)), (20.9, (0.66, 0.34, 0.26))):
        with kit.at(x, 0.0, -16.4, turn=90 + kit.between(-4, 4), tilt=5):
            afloat.bicycle(kit, tone, "own", False)
    with kit.at(-15.2, 0.0, -16.6, turn=4):
        depot_yard.cabinet(kit)
    for x in (-8.2, 23.9, -25.6):
        with kit.at(x, 0.0, -15.7):
            cargo.bin_(kit)
    # The left end: a wedge, a flat block and a rail for who learns to skate.
    with kit.at(-27.4, 0.0, -7.6, turn=-90):
        life.ramp(kit)
    with kit.at(-27.4, 0.0, -4.4, turn=90):
        life.ramp(kit)
    with kit.light(8.0):
        kit.use("concrete", life.RAW)
        kit.box((-28.6, -0.1, 2.0), (-27.2, 0.36, 6.2), 0.0, 2)
    for z in (-10.8, 10.2):
        with kit.at(-26.4, 0.0, z, turn=90):
            life.jersey(kit, 0 if z < 0 else 5)
    # The right end: two tables for table tennis.
    for z in (-5.0, 3.2):
        with kit.at(27.2, 0.0, z, turn=90):
            life.table_tennis(kit)
    for z in (-10.4, 9.8):
        with kit.at(28.6, 0.0, z, turn=90):
            life.planter(kit, 2.9)
    # Behind the camera.
    for i, x in enumerate((-21.0, -14.4, 14.4, 21.0)):
        with kit.at(x, 0.0, p.NEAR - 1.0):
            life.jersey(kit, (3, 0, 1, 2)[i])
    for x in (-6.8, 6.8):
        with kit.at(x, 0.0, p.NEAR - 0.9):
            homes.hedge(kit, -3.4, 3.4, 0.8, 0.55)
    for x, z, turn in POSTS:
        with kit.at(x, 0.0, z, turn=turn):
            behind.street_lamp(kit)


def _sides(kit):
    """A wall with a snake on the left, garages on the right, flats behind."""
    with kit.at(-p.SIDE_FRONT, 0.0, 0.0, turn=90):
        # Seen from the pitch x runs towards it from the right.
        life.plain_wall(kit, -24.0, 16.4, 3.2)
        with kit.at(-9.2, 0.06, 0.0):
            murals.snake().lay(kit, density=7.0)
        with kit.at(-22.6, 0.06, 0.0):
            murals.faces(9.0, 3.0).lay(kit, density=6.0)
    with kit.at(p.SIDE_FRONT, 0.0, 0.0, turn=-90):
        life.garages(kit, -16.4, 9.4, 3.3, 33, 2)
        life.plain_wall(kit, 9.6, 24.0, 3.2)
        with kit.at(11.0, 0.06, 0.0):
            murals.throw_ups(11.0, 2.9, 45, 3).lay(kit, density=6.0)
    for s, seeds in ((-1, (5, 12, 8)), (1, (9, 4, 15))):
        for (z, wide, floors), seed in zip(((-7.0, 20.0, 7), (16.0, 20.0, 5), (40.0, 22.0, 8)), seeds):
            with kit.at(s * 53.0, 0.0, z, turn=-90 * s):
                behind.block(kit, wide, floors, seed, 2.4)


def _behind(land, kit):
    behind.bank(land, kit)
    behind.train(kit, -5.0, p.TRACKS[0])
    with kit.at(24.9, 0.0, p.BANK[0] + 0.1):
        behind.steps(kit, 2.0, 14)
    for x, z in BACK_POSTS:
        with kit.at(x, 0.0, z):
            behind.street_lamp(kit)
    kit.coarse = True
    for x, z, wide, floors, seed in ((-84.0, -70.0, 30.0, 8, 2), (-50.0, p.FLATS, 26.0, 6, 21),
                                     (-19.0, -69.0, 27.0, 9, 6),
                                     (36.0, -68.0, 26.0, 7, 11), (65.0, p.FLATS, 24.0, 9, 14),
                                     (96.0, -72.0, 28.0, 6, 25),
                                     (-36.0, -104.0, 30.0, 11, 31), (62.0, -106.0, 30.0, 12, 37)):
        with kit.at(x, 0.0, z):
            behind.block(kit, wide, floors, seed, 1.0, back=False)
    for x, wide, floors, seed in ((-66.0, 26.0, 6, 51), (-36.0, 26.0, 5, 54), (-5.0, 28.0, 7, 57), (28.0, 26.0, 5, 61),
                                  (60.0, 28.0, 6, 66)):
        with kit.at(x, 0.0, p.NEAR_FRONT + 7.0, turn=180):
            behind.block(kit, wide, floors, seed, 1.2, back=False)
    kit.coarse = False


def build():
    """All kits with the set of materials each uses."""
    paving = Kit("Paving", seed=3)
    ground.ground(paving)
    water = Kit("Puddles", seed=4)
    ground.puddles(water)
    # What the puddles show is one mesh, for it is drawn twice.
    under = Kit("Under", seed=5)
    under.asleep = 0.1
    _piers(under)
    _walls(under)
    _stand(under)
    # The rest in as few as possible, for each costs the game time.
    near = Kit("Near", seed=9)
    _below(near)
    _deck(near)
    tubes = Kit("Tubes", seed=12)
    _shining(tubes)
    strip = Kit("Strip", seed=13)
    _strip(strip)
    land, town = Kit("LandWalls", seed=17), Kit("Town", seed=19)
    town.asleep = 0.62
    _sides(town)
    _behind(land, town)
    return [(paving, "ground"), (water, "things"), (under, "things"), (near, "things"), (tubes, "things"),
            (strip, "things"), (land, "ground"), (town, "things")]


## Kits that throw no shadow in the evening, when the sun is so low that they
## would shade a pitch the match shows in the sun.
TALL = ("Town", "LandWalls")


def stand_ins():
    """What throws light without being part of the place: the pitch."""
    mesh = bpy.data.meshes.new("pitch")
    x, z = p.CAGE_X, p.CAGE_Z
    mesh.from_pydata([(-x, -z, 0.0), (x, -z, 0.0), (x, z, 0.0), (-x, z, 0.0)], [], [(0, 1, 2, 3)])
    layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
    layer.data.foreach_set("color", [0.14, 0.09, 0.24, 1.0])
    thing = bpy.data.objects.new("pitch", mesh)
    bpy.context.scene.collection.objects.link(thing)
    return [thing]


def tufts():
    """Where grass and weeds grow, for the game: x and z in centimetres, a
    turn in degrees, a size and a tone in percent."""
    rng = np.random.default_rng(95)
    found = {"Grass": [], "Tall": [], "Weed": [], "Dandelion": [], "Daisy": []}

    def put(kind, x, z, low=70, high=120):
        found[kind].append([round(x * 100), round(z * 100), int(rng.integers(0, 360)), int(rng.integers(low, high)),
                            int(rng.integers(0, 100))])

    # Behind the fence at the back, where the sun comes in from the side.
    for _ in range(190):
        put("Grass", rng.uniform(18.4, 29.8), rng.uniform(-40.8, -38.5), 70, 135)
    for _ in range(40):
        put(str(rng.choice(["Tall", "Weed", "Weed", "Dandelion"])), rng.uniform(18.4, 29.8), rng.uniform(-40.8, -38.6),
            80, 125)
    # In the cracks along the cage and along the walls of the side streets.
    for _ in range(190):
        x = rng.uniform(-23.0, 23.0)
        if min(abs(abs(x) - 4.4), abs(abs(x) - 3.2)) > 0.6:
            put("Grass", x, -13.45 - abs(rng.normal(0.0, 0.16)), 50, 105)
    for _ in range(70):
        put(str(rng.choice(["Grass", "Grass", "Grass", "Weed"])), rng.uniform(-30.5, 30.5),
            p.FRONT + 0.62 + rng.uniform(-0.06, 0.1), 45, 85)
    for s in (-1, 1):
        for _ in range(70):
            put("Grass", s * (p.SIDE_FRONT - 0.12 - abs(rng.normal(0.0, 0.1))), rng.uniform(-16.0, 19.0), 55, 105)
        for _ in range(50):
            put("Grass", s * (p.CAGE_X + 0.3 + abs(rng.normal(0.0, 0.14))), rng.uniform(-13.0, 13.0), 50, 100)
        for _ in range(12):
            put("Weed", s * (p.SIDE_FRONT - 0.25), rng.uniform(-16.0, 19.0), 60, 95)
    # The grass behind the camera.
    for a, c in ((-31.0, -18.1), (-10.9, -2.6), (2.6, 10.9), (18.1, 31.0)):
        for _ in range(round((c - a) * 2.7 * 4)):
            put("Grass", rng.uniform(a, c), rng.uniform(15.9, 18.5), 55, 105)
        for _ in range(round((c - a) * 0.7)):
            put(str(rng.choice(["Daisy", "Daisy", "Dandelion"])), rng.uniform(a, c), rng.uniform(16.0, 18.4), 70, 110)
    return found
