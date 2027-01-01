# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the old market together: which thing stands where. Imported by
build.py."""
import math

import bpy
import numpy as np

import ashore
import buildings as b
import cargo
import homes
import market_goods as goods
import market_ground
import market_hall as hall
import market_houses as houses
import market_plan as p
import market_square as square
import market_stalls as stalls
from kit import Kit


def _far_row():
    """The houses one looks at in a match: where each begins and ends, and
    what it is like."""
    salt, sage = ("plaster", "own", houses.SALT), ("plaster", "own", (0.8, 0.81, 0.69))
    return [(p.LANE_W[1], -17.7, dict(top="gable", look=salt, oak=0, arches=2, emblem="shears", flowers=0.7,
                                      ends=(-1,), shop="book")),
            (-17.7, p.PLOT[0], dict(top="step", look=sage, bays=3, bay_at=0.0, arches=2, emblem="key",
                                    flowers=0.0, ends=(1,), shop="cup")),
            (*p.CAFE, dict(top="eaves", look=("plaster", "wall", (1, 1, 1)), bays=4, arches=0, emblem="teapot",
                           shutter=houses.GREEN, flowers=0.85, open_ground=hall.cafe_ground)),
            (p.CAFE[1], p.LANE_E[0], dict(top="gable", look=("plaster", "wall_2", (1, 1, 1)), oak=1, arches=2,
                                          emblem="pretzel", flowers=0.7, ends=(1,), shop="bread", rose=True))]


## The rows that go on past the lanes: x0, x1, seed, the first kind, signs.
PAST = [(-47.0, p.LANE_W[0], 910, 2, {2: "boot"}), (p.LANE_E[1], 47.0, 920, 4, {0: "hat"})]


## Lanterns on brackets along the far row: x.
BRACKETS = (-38.2, -17.7, 20.8, 36.0)


def lamps():
    """Where light comes from at night: a place and how strong."""
    out = [((x, 3.42, z), 0.75) for x, z in p.LANTERNS]
    out += [((x, 4.55, p.FAR_FRONT + 1.2), 0.5) for x in BRACKETS]
    # Under the arches, before the café and over the steps of the hall.
    for x0, x1, more in _far_row():
        if more["arches"]:
            out.append((((x0 + x1) / 2, 2.9, p.FAR_FRONT - p.ARCADE * 0.48), 0.5))
        else:
            out += [((x, 2.4, p.FAR_FRONT + 0.9), 0.4) for x in (x0 + 2.0, x1 - 2.0)]
    middle = sum(p.HALL) / 2
    out += [((middle + s * 1.95, 3.1, p.FAR_FRONT + 0.5), 0.3) for s in (-1, 1)]
    for x0, x1, *_ in PAST:
        out += [((x0 + (x1 - x0) * t, 2.9, p.FAR_FRONT - p.ARCADE * 0.48), 0.45) for t in (0.17, 0.5, 0.83)]
    for s in (-1, 1):
        out += [((s * (p.SIDE_FRONT + p.ARCADE * 0.48), 2.9, z), 0.45) for z in np.arange(-21.0, 22.0, 7.0)]
    # The bulbs of the stalls.
    for x, z, turn, *_ in (*p.STALLS, *p.STALLS_2, *p.STALLS_3):
        a = math.radians(turn)
        for u in (-0.75, 0.75):
            out.append(((x + math.cos(a) * u + math.sin(a) * 0.3, 2.02, z - math.sin(a) * u + math.cos(a) * 0.3),
                    0.085))
    out.append(((p.FLOWERS[0], 2.1, p.FLOWERS[1] + 0.5), 0.1))
    # What all the windows together throw on the fronts across the square.
    out += [((x, 11.5, p.FAR_FRONT + 4.5), 0.55) for x in (-34.0, -21.0, -7.0, 5.0, 17.0, 31.0)]
    out += [((s * (p.SIDE_FRONT - 4.5), 11.5, z), 0.45) for s in (-1, 1) for z in (-16.0, 0.0, 16.0)]
    out += [((x, 11.5, p.NEAR_FRONT - 4.5), 0.45) for x in (-26.0, -9.0, 9.0, 26.0)]
    out.append((((p.LANE_W[0] + p.LANE_W[1]) / 2, 3.2, -43.0), 0.5))
    out.append((((p.LANE_E[0] + p.LANE_E[1]) / 2, 3.2, -43.0), 0.5))
    return out


def _front(walls, kit):
    """The far side of the square."""
    for i, (x0, x1, more) in enumerate(_far_row()):
        with b.both(walls, kit, (x0 + x1) / 2, 0.0, p.FAR_FRONT):
            houses.house(walls, kit, x1 - x0, 900 + i * 3, density=9.0, **more)
    with b.both(walls, kit, sum(p.HALL) / 2, 0.0, p.FAR_FRONT):
        hall.hall(walls, kit)
    with kit.at(sum(p.CAFE) / 2, 0.0, p.FAR_FRONT), kit.light(0.0):
        hall.terrace(kit)
    for x in BRACKETS:
        with kit.at(x, 4.75, p.FAR_FRONT + 0.34):
            houses.bracket_lamp(kit)
    for x0, x1, seed, first, emblems in PAST:
        with b.both(walls, kit, 0.0, 0.0, p.FAR_FRONT):
            houses.row(walls, kit, x0, x1, seed, flat=abs(x0 + x1) > 80, density=7.0, first=first,
                       emblems=emblems.items())
    _over_lane(kit, *p.LANE_W, -37.5, 2)
    _plot(walls, kit)


def _over_lane(kit, x0, x1, z, oak):
    """A room on an arch across a lane, from house to house."""
    half = (x1 - x0) / 2
    look = ("plaster", "own", houses.SALT)
    with kit.at((x0 + x1) / 2, 0.0, z):
        with kit.light(5.0):
            houses.arcade(kit, half, 4.3, 1, ("concrete", "own", houses.SAND), True, pier=0.7, thick=3.0)
            houses.wall(kit, -half, half, 4.3, 7.3, [(-1.1, 5.25, -0.2, 6.6), (0.2, 5.25, 1.1, 6.6)], look=look)
        with kit.light(0.0):
            for x in (-0.65, 0.65):
                b.window(kit, x, 5.25, 0.9, 1.35, z=-0.12, paint=houses.WHITE, stone=False, sharp=True)
            houses.timbering(kit, half, 4.3, 7.3, [(-0.65, 5.25, 0.9, 1.35), (0.65, 5.25, 0.9, 1.35)], houses.OAK[oak])
            kit.use("slates", houses.ROOFS[2])
            for s in (-1, 1):
                kit.surface([[(-half, 7.2, -1.5 + s * 1.9), (half, 7.2, -1.5 + s * 1.9)],
                             [(-half, 9.0, -1.5), (half, 9.0, -1.5)]], flip=s < 0)
    with kit.at((x0 + x1) / 2, 0.0, z - 3.0, turn=180), kit.light(1.0):
        houses.wall(kit, -half, half, 4.3, 7.3, look=look)


def _plot(walls, kit):
    """The plot beside the town hall: a wall with a gate closes it at the
    back, whatever stands on it."""
    x0, x1 = p.PLOT
    z = p.FAR_FRONT - p.DEEP - 1.4
    m = (x0 + x1) / 2
    stone = ("concrete", "own", houses.SAND)
    with kit.at(m, 0.0, z):
        half = (x1 - x0) / 2
        with kit.light(5.0):
            houses.wall(kit, -half, -1.5, -0.1, 3.2, look=stone)
            houses.wall(kit, 1.5, half, -0.1, 3.2, look=stone)
        with kit.light(0.0):
            for s in (-1, 1):
                a, c = sorted((s * 1.5, s * half))
                kit.use("concrete", houses.SAND)
                kit.box((a, 3.2, -0.25), (c, 3.36, 0.1), 0.0, 0)
                kit.box((s * 1.72 - 0.3, -0.1, -0.35), (s * 1.72 + 0.3, 3.7, 0.25), 0.03, 1)
                with kit.at(s * 1.72, 3.7, -0.05):
                    kit.turned([(0.3, 0.0), (0.3, 0.08), (0.12, 0.14), (0.24, 0.3), (0.24, 0.42), (0.0, 0.6)], 10)
            for i in range(17):
                kit.use("iron", (0.5, 0.55, 0.52))
                x = -1.36 + i * 0.17
                kit.box((x - 0.014, 0.05, -0.06), (x + 0.014, 2.5 + 0.3 * math.cos(x * 1.05), -0.03), 0.0, 1)
            for y in (0.25, 1.3, 2.35):
                kit.box((-1.42, y, -0.065), (1.42, y + 0.045, -0.025), 0.0, 0)
            homes.climber(kit, [(-half + 0.5, 0.0), (-half + 0.6, 1.7), (-half + 1.6, 2.7), (-half + 2.9, 3.1)],
                          homes.ROSES[2], 8)


def _stalls(kit):
    for i, (x, z, turn, what, stripes) in enumerate((*p.STALLS, *p.STALLS_2, *p.STALLS_3)):
        kit.coarse = i >= len(p.STALLS)
        with kit.at(x, 0.0, z, turn=turn):
            stalls.stall(kit, what, stripes, i)
    kit.coarse = False
    x, z, turn = p.FLOWERS
    with kit.at(x, 0.0, z, turn=turn):
        stalls.flower_stand(kit)
    for (x, z, turn), make in ((p.CART, stalls.pumpkin_cart), (p.TRICYCLE, stalls.tricycle)):
        with kit.at(x, p.GROUND, z, turn=turn):
            make(kit)
    x, z, turn = p.BARROW
    with kit.at(x, p.GROUND, z, turn=turn):
        cargo.handcart(kit)
    # Stacks of crates, sacks and baskets between the stalls.
    for x, z, turn, high in ((-13.1, -19.7, 8, 4), (9.9, -19.2, -6, 3), (20.8, -19.4, 4, 4), (-25.5, -18.9, 12, 3),
                             (-15.5, -25.8, 2, 5), (21.3, -26.0, 84, 4)):
        for k in range(high):
            with kit.at(x + kit.between(-0.03, 0.03), p.GROUND + k * 0.3, z, turn=turn + kit.between(-4, 4)):
                goods.tray(kit, 0.0, 0.0, 0.72, 0.5, 0.28, (0.74, 0.6, 0.44))
                if k == high - 1:
                    goods.heap(kit, 0.0, 0.0, 0.66, 0.44, 0.045, [goods.APPLES, goods.GREENS, goods.ORANGES][k % 3],
                            0.22)
    for x, z in ((-21.3, -19.5), (-21.0, -19.0), (16.8, -19.5)):
        with kit.at(x, p.GROUND, z, turn=x * 30):
            cargo.sack(kit, 0.95)


def _square(kit):
    """What stands about."""
    market_ground.edging(kit)
    kit.density = 0.0
    x, z = p.FOUNTAIN
    with kit.at(x, 0.0, z):
        square.fountain(kit)
    kit.density = 0.0
    square.flock(kit)
    for x, z in p.LANTERNS:
        with kit.at(x, p.GROUND, z):
            ashore.lantern(kit)
    for x, z in ((-17.4, -15.7), (9.4, -15.7), (-25.0, 11.0), (25.0, -11.5), (24.9, 11.0)):
        with kit.at(x, p.GROUND, z):
            cargo.bin_(kit)
    # Tubs before the arcades, troughs of flowers on the near side.
    for x in (-23.4, -12.6, -3.0, 21.3, 26.4):
        with kit.at(x, p.WALK, p.FAR_FRONT + 0.8):
            square.round_tub(kit, 0.46)
    for x in (-18.5, -6.5, 6.5, 18.5):
        with kit.at(x, 0.0, 18.3):
            square.planter(kit)
    for s in (-1, 1):
        for z in (-12.0, 0.5, 13.0):
            with kit.at(s * 35.6, 0.0, z, turn=90):
                square.planter(kit, 2.3)
    with kit.at(-26.8, 0.0, -14.0, turn=20):
        ashore.post_box(kit)
    with kit.at(12.2, p.GROUND, -27.9, turn=-12):
        ashore.board(kit)


def _sides(walls, kit):
    """The rows at both ends of the square and behind the camera, looking at
    the pitch."""
    with b.both(walls, kit, 0.0, 0.0, p.NEAR_FRONT, turn=180):
        houses.row(walls, kit, -38.0, 38.0, 970, flat=True, density=3.0, first=5, emblems=((3, "pretzel"), (8, "key")))
    for s, seed, first in ((-1, 930, 1), (1, 950, 6)):
        with b.both(walls, kit, s * p.SIDE_FRONT, 0.0, 0.0, turn=-90 * s):
            houses.row(walls, kit, *p.SIDE_Z, seed, flat=True, density=5.0, first=first,
                       emblems=((1, "fish"), (4, "hat")) if s < 0 else ((2, "boot"), (5, "flowers")))


def _town(walls, kit):
    """The streets behind: the same houses with less to them."""
    kit.coarse = walls.coarse = True
    for s, x0, x1 in ((-1, -p.OUTER, -47.0), (1, 47.0, p.OUTER)):
        with b.both(walls, kit, 0.0, 0.0, p.FAR_FRONT):
            houses.row(walls, kit, x0, x1, 960 + s, near=False, density=2.0, first=3, arcades=False)
        x0, x1 = (38.0, p.OUTER) if s > 0 else (-p.OUTER, -38.0)
        with b.both(walls, kit, 0.0, 0.0, p.NEAR_FRONT, turn=180):
            houses.row(walls, kit, x0, x1, 975 + s, near=False, density=1.2, first=2, arcades=False)
    with b.both(walls, kit, 0.0, 0.0, p.SECOND):
        houses.row(walls, kit, -58.0, 58.0, 1000, near=False, density=1.6, first=0, arcades=False, storeys=(3, 4),
                   hidden=lambda x: min(abs(x - lane) for lane in (-30.0, -7.0, 33.0)) > 8.0)
    with b.both(walls, kit, 0.0, 0.0, p.THIRD):
        houses.row(walls, kit, -50.0, 14.0, 1030, near=False, density=0.8, first=4, arcades=False, storeys=(4, 4),
                   hidden=True)
    with b.both(walls, kit, 0.0, 0.0, p.SECOND_NEAR, turn=180):
        houses.row(walls, kit, -60.0, 60.0, 1060, near=False, density=0.8, first=2, arcades=False, storeys=(3, 4),
                   hidden=True)
    for s in (-1, 1):
        # Along the streets that lead away at the corners, and behind the sides.
        with b.both(walls, kit, s * p.SECOND_SIDE, 0.0, 0.0, turn=-90 * s):
            houses.row(walls, kit, -24.0, 24.0, 1090 + 20 * s, near=False, density=0.8, first=3, arcades=False,
                       storeys=(3, 4), hidden=True)
        for front, turn in ((p.SIDE_Z[0], 180), (p.SIDE_Z[1], 0)):
            x0, x1 = (48.6, 62.0) if (s > 0) == (turn == 0) else (-62.0, -48.6)
            with b.both(walls, kit, 0.0, 0.0, front, turn=turn):
                houses.row(walls, kit, x0, x1, 1130 + 7 * s + turn, near=False, density=1.2, first=6, arcades=False)
    with b.both(walls, kit, 24.0, 0.0, -92.0):
        hall.church(walls, kit)


def build():
    """All kits with the set of materials each uses."""
    paving = Kit("Paving", seed=3)
    market_ground.ground(paving)
    thing, stall = Kit("Square", seed=5), Kit("Stalls", seed=7)
    _square(thing)
    _stalls(stall)
    # All there is of brick are the chimneys.
    walls = Kit("RoofWalls", seed=11)
    front, side, town = Kit("Front", seed=13), Kit("Side", seed=17), Kit("Town", seed=21)
    front.asleep = 0.3
    _front(walls, front)
    side.asleep = 0.5
    _sides(walls, side)
    town.asleep = 0.6
    _town(walls, town)
    for kit in (paving, thing, stall, walls, front, side, town):
        print("%-10s %7d" % (kit.name, kit.triangles()))
    return [(paving, "ground"), (walls, "ground"), (thing, "things"), (stall, "things"), (front, "things"),
            (side, "things"), (town, "things")]


## Kits that throw no shadow in the evening, when the sun is so low that they
## would shade a pitch the match shows in the sun.
TALL = ("Side", "Town", "RoofWalls")


def stand_ins():
    """What throws light without being part of the square: the pitch."""
    mesh = bpy.data.meshes.new("pitch")
    x, z = p.CAGE_X, p.CAGE_Z
    mesh.from_pydata([(-x, -z, 0.0), (x, -z, 0.0), (x, z, 0.0), (-x, z, 0.0)], [], [(0, 1, 2, 3)])
    layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
    layer.data.foreach_set("color", [0.36, 0.33, 0.28, 1.0])
    thing = bpy.data.objects.new("pitch", mesh)
    bpy.context.scene.collection.objects.link(thing)
    return [thing]


def tufts():
    """Where grass and weeds grow in the joints, for the game: x and z in
    centimetres, a turn in degrees, a size and a tone in percent."""
    rng = np.random.default_rng(121)
    found = {"Grass": [], "Tall": [], "Weed": [], "Dandelion": [], "Daisy": []}

    def put(kind, x, z, low=50, high=95):
        found[kind].append([round(x * 100), round(z * 100), int(rng.integers(0, 360)), int(rng.integers(low, high)),
                            int(rng.integers(0, 100))])

    # Along the kerbs and the walls, a few around the fountain and the cage.
    for _ in range(150):
        x = rng.uniform(-37.0, 37.0)
        put("Grass", x, p.FAR_FRONT + p.PAVEMENT + 0.13 + rng.uniform(0.0, 0.08))
    for _ in range(90):
        s = 1 if rng.random() < 0.5 else -1
        put("Grass", s * (p.SIDE_FRONT - 0.13 - rng.uniform(0.0, 0.08)), rng.uniform(-24.0, 24.0))
    for _ in range(110):
        s = 1 if rng.random() < 0.5 else -1
        x, z = (rng.uniform(-23.0, 23.0), s * (p.CAGE_Z + 0.16)) if rng.random() < 0.65 else \
            (s * (p.CAGE_X + 0.16), rng.uniform(-13.0, 13.0))
        put("Grass", x + rng.uniform(-0.05, 0.05), z + rng.uniform(-0.05, 0.05), 45, 85)
    for _ in range(30):
        a = rng.uniform(0, 2 * math.pi)
        put("Grass", p.FOUNTAIN[0] + math.sin(a) * (p.FOUNTAIN_R + 0.06),
            p.FOUNTAIN[1] + math.cos(a) * (p.FOUNTAIN_R + 0.06), 45, 80)
    for _ in range(26):
        x = rng.uniform(-37.0, 37.0)
        put("Weed" if rng.random() < 0.6 else "Dandelion", x, p.FAR_FRONT + p.PAVEMENT + 0.16, 55, 95)
    for _ in range(40):
        put("Grass", rng.uniform(*p.PLOT), p.FAR_FRONT - p.DEEP - 1.3 + rng.uniform(0.0, 0.3), 70, 120)
    for _ in range(12):
        put("Tall", rng.uniform(*p.PLOT), p.FAR_FRONT - p.DEEP - 1.25 + rng.uniform(0.0, 0.2), 60, 100)
        put("Daisy", rng.uniform(*p.PLOT), p.FAR_FRONT - p.DEEP - 1.1 + rng.uniform(0.0, 0.2), 60, 90)
    return found
