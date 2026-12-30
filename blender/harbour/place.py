# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the harbour together: which thing stands where. Imported by build.py."""
import bpy
import numpy as np

import boats
import buildings
import cargo
import car
import plan as p
import quay
import shore
import trees
from kit import Kit


def _along_the_edge(kit):
    """What belongs to the quay: coping, rails, bollards, ladders, lamps."""
    quay.edge(kit)
    quay.rails(kit)
    kit.density = 0.0
    ropes = {-33.0: 3, -18.0: 3, -10.5: 2, 4.5: 3, 12.0: 2, 27.0: 2}
    for i in range(17):
        x = -63.0 + i * 7.5
        with kit.at(x, 0.0, p.EDGE + 0.95):
            quay.bollard(kit, ropes.get(x, 0))
    for x in (-15.2, 25.4, -39.0):
        with kit.at(x, 0.0, p.EDGE):
            quay.ladder(kit)
    for x in (-30.4, -21.6, -1.0, 9.0, 23.4, 36.0):
        with kit.at(x, 0.0, p.EDGE + 0.34):
            quay.ring(kit)
    for x, z, turn in LAMPS:
        with kit.at(x, 0.0, z, turn=turn):
            quay.lamp(kit)


## Where lamps stand and which way they lean, in degrees: x, z, turn. The game
## lays a pool of light under each.
LAMPS = [(-20.6, -20.0, 0), (-0.4, -20.0, 0), (14.6, -20.0, 0), (34.0, -20.0, 0), (-38.5, -19.8, 0),
         (-28.6, 12.4, 90), (28.6, 12.4, -90), (-12.0, 28.68, 180), (12.0, 28.68, 180),
         (-36.0, 28.68, 180), (36.0, 28.68, 180)]


def lamps():
    """Where light comes from at night: a place and how strong."""
    out = []
    for x, z, turn in LAMPS:
        a = np.radians(turn)
        out.append(((x + np.sin(a) * 1.1, 4.5, z + np.cos(a) * 1.1), 1.0))
    for z in (11.8, 2.4, -7.0):
        out.append(((-34.5 + 0.47, 3.28, z), 0.35))
    for x in (-68.0, -40.0, -14.0, 16.0, 42.0, 74.0):
        out.append(((x, 5.2, p.FAR_EDGE - 3.45), 1.4))
    return out


def _moor(kit, a, b, sag=0.25, radius=0.02):
    kit.density = 0.0
    kit.rope(quay.hang(a, b, sag), radius)


def _boats(kit):
    edge = p.EDGE
    with kit.at(-3.5, p.WATER, edge - 3.1):
        boats.barge(kit)
    with kit.at(-25.4, p.WATER, edge - 2.2, turn=180):
        boats.fishing_boat(kit)
    with kit.at(16.6, p.WATER, edge - 8.0, turn=-90):
        boats.launch(kit)
    with kit.at(21.7, p.WATER, edge - 10.0, turn=82):
        boats.rowing_boat(kit)
    with kit.at(21.9, p.WATER, edge - 5.2, turn=96):
        boats.rowing_boat(kit, "first", False)
    with kit.at(19.3, 0.0, edge):
        quay.jetty(kit)
    kit.density = 0.0
    # Boats at moorings in the basin.
    for x, z, turn, long, by, cover in ((-13.0, -46.0, 14, 8.0, "second", (0.25, 0.35, 0.5)),
                                        (9.5, -55.0, 20, 9.0, "own", (0.5, 0.22, 0.18)),
                                        (33.0, -44.0, 8, 7.4, "first", (0.86, 0.84, 0.78)),
                                        (-40.0, -58.0, 17, 8.6, "second", (0.3, 0.42, 0.36)),
                                        (55.0, -58.0, 12, 8.2, "third", (0.25, 0.35, 0.5))):
        with kit.at(x, p.WATER, z, turn=turn):
            boats.sailing_boat(kit, long, by, cover)
        a = np.radians(turn)
        ahead = (x + np.cos(a) * (long * 0.75 + 1.0), z - np.sin(a) * (long * 0.75 + 1.0))
        with kit.at(ahead[0], p.WATER, ahead[1]):
            boats.buoy(kit, (0.85, 0.42, 0.16))
    with kit.at(-29.0, p.WATER, -39.0, turn=-24):
        boats.rowing_boat(kit)
    for x, z, paint in ((3.5, -36.5, (0.72, 0.2, 0.15)), (46.0, -33.0, (0.24, 0.42, 0.34))):
        with kit.at(x, p.WATER, z):
            boats.buoy(kit, paint)
    # Lines ashore.
    top, on = p.WATER, 0.3
    for a, b in (((-15.0, top + 1.75, edge - 2.6), (-18.0, on, edge + 0.95)),
                 ((-14.0, top + 1.7, edge - 1.4), (-10.5, on, edge + 0.95)),
                 ((7.4, top + 2.1, edge - 2.3), (12.0, on, edge + 0.95)),
                 ((6.0, top + 1.9, edge - 1.5), (4.5, on, edge + 0.95)),
                 ((-29.4, top + 1.5, edge - 1.6), (-33.0, on, edge + 0.95)),
                 ((-20.8, top + 1.2, edge - 1.5), (-18.0, on, edge + 0.95))):
        _moor(kit, a, b, 0.16)


def _cargo(kit):
    """What lies about on the quay between the cage and the water."""
    put = kit.at
    kit.density = 0.0

    # Left of the middle: the fishermen's corner.
    with put(-23.6, 0.0, -16.9, turn=8):
        cargo.fish_boxes(kit, 4, 5)
    with put(-26.6, 0.0, -17.3, turn=-14):
        cargo.fish_boxes(kit, 2, 3)
    with put(-19.6, 0.0, -17.6, turn=20):
        cargo.net_heap(kit, (1.5, 0.62, 1.0), (0.26, 0.42, 0.38))
    with put(-17.3, 0.0, -17.1, turn=-30):
        cargo.net_heap(kit, (1.1, 0.42, 0.8), (0.55, 0.33, 0.2), 6)
    with put(-15.6, 0.0, -17.5, turn=4):
        cargo.pots(kit, 3, 2, 3)
    with put(-13.4, 0.0, -17.0):
        cargo.coil(kit)
    # The middle: what the barge has brought.
    for x, z, turn, size, tone in ((-9.7, -17.4, 5, (1.3, 1.0, 1.0), 1.0),
                                   (-8.2, -17.7, -7, (1.1, 0.85, 0.9), 0.86),
                                   (-7.1, -17.1, 22, (0.8, 0.62, 0.7), 1.0)):
        with put(x, 0.0, z, turn=turn):
            cargo.crate(kit, size, tone)
    with put(-9.5, 1.02, -17.4, turn=-6):
        cargo.crate(kit, (0.95, 0.75, 0.8), 0.92)
    with put(-1.7, 0.0, -17.7, turn=3):
        cargo.pallets(kit, 5)
    with put(-0.1, 0.0, -17.4, turn=-12):
        cargo.sacks(kit)
    with put(1.6, 0.0, -17.6):
        cargo.barrel(kit)
    with put(2.3, 0.0, -17.25, turn=50):
        cargo.barrel(kit, 0.88)
    with put(2.35, 0.0, -18.0, turn=120):
        cargo.barrel(kit, 0.94)
    with put(6.9, 0.0, -17.6, turn=196):
        cargo.handcart(kit)
    # The right: towards the jetty and the crane.
    with put(10.4, 0.0, -17.6, turn=-35):
        cargo.anchor(kit)
    with put(13.0, 0.0, -17.4, turn=180):
        cargo.life_ring(kit)
    with put(16.4, 0.0, -17.2, turn=70):
        cargo.coil(kit, 0.36, 2)
    for i, (x, z, paint, by) in enumerate(((21.2, -17.3, (0.2, 0.36, 0.5), "own"),
                                           (21.85, -17.45, (1, 1, 1), "accent"),
                                           (21.5, -16.75, (0.2, 0.36, 0.5), "own"),
                                           (24.1, -17.9, (1, 1, 1), "third"))):
        with put(x, 0.0, z, turn=i * 70):
            cargo.drum(kit, paint, by)
    with put(25.8, 0.0, -17.0, turn=88):
        cargo.pallets(kit, 3)
    with put(-29.0, 0.0, -17.6, turn=12):
        cargo.barrel(kit)
    # Behind the ends of the cage.
    with put(27.0, 0.0, -9.8, turn=94):
        cargo.pallets(kit, 6)
    with put(27.3, 0.0, -7.4, turn=80):
        cargo.crate(kit, (1.2, 0.95, 1.0), 0.95)
    with put(27.2, 0.0, 7.6, turn=15):
        cargo.barrel(kit)
    with put(-27.6, 0.0, -9.5, turn=90):
        cargo.crate(kit, (1.4, 1.1, 1.1), 0.9)
    with put(-27.5, 0.0, -7.8, turn=70):
        cargo.crate(kit, (1.0, 0.8, 0.8))
    with put(-27.8, 0.0, 3.0, turn=95):
        cargo.sacks(kit)
    for x, z in ((-24.6, -11.0), (24.6, 9.0), (-15.0, 18.4), (15.0, 18.4)):
        with put(x, 0.0, z):
            cargo.bin_(kit)
    # Gulls where nobody disturbs them.
    for x, y, z, turn in ((-10.5, 0.625, p.EDGE + 0.95, 30), (19.8, 0.8, p.EDGE - 15.4, 200),
                          (0.8, 0.06, p.EDGE + 0.3, 80), (2.0, 0.06, p.EDGE + 0.34, 140),
                          (27.0, 0.625, p.EDGE + 0.95, 10), (-31.0, 0.06, p.EDGE + 0.3, 60),
                          (15.4, 0.0, -18.6, 250), (-9.6, 1.79, -17.3, 120)):
        with put(x, y, z):
            cargo.gull(kit, turn)
    # Low things on the near side of the cage.
    for x in (-18.0, -6.0, 6.0, 18.0):
        with put(x, 0.0, 18.35):
            _planter(kit)


def _planter(kit):
    """Flowers in a half barrel."""
    kit.use("timber", (0.62, 0.48, 0.36))
    kit.turned([(0.36, 0.0), (0.42, 0.22), (0.44, 0.42), (0.4, 0.42), (0.38, 0.36), (0.0, 0.36)], 16)
    kit.use("iron")
    for y, r in ((0.08, 0.392), (0.33, 0.44)):
        kit.turned([(r, y), (r + 0.006, y), (r + 0.012, y + 0.04), (r + 0.004, y + 0.04)], 16)
    for i in range(3):
        with kit.at((i - 1) * 0.2, 0.34, 0.12 * (i % 2) - 0.05, turn=i * 70):
            boats.flowers(kit)


def _land(walls, kit):
    """The buildings on our side."""
    # Brick stores at the left end, their gables towards the pitch.
    for i, z in enumerate((11.8, 2.4, -7.0)):
        with buildings.both(walls, kit, -34.5, 0.0, z, turn=90):
            buildings.store(walls, kit, with_sign=i == 1,
                            gate_paint=[(0.5, 0.63, 0.57), (0.5, 0.63, 0.57), (0.68, 0.36, 0.27)][i])
    with kit.at(-31.6, 0.0, -16.6, turn=24):
        buildings.hut(kit)
    # Containers at the right end.
    kit.density = 9.0
    for x, y, z, turn, by, paint in ((35.8, 0.0, -11.0, 91, "first", (1, 1, 1)),
                                     (38.6, 0.0, -10.8, 90, "own", (0.72, 0.36, 0.26)),
                                     (41.4, 0.0, -11.1, 90, "own", (0.8, 0.78, 0.7)),
                                     (37.0, 2.6, -10.9, 89, "third", (1, 1, 1)),
                                     (36.2, 0.0, -3.2, 90, "own", (0.25, 0.37, 0.48)),
                                     (39.1, 0.0, -3.4, 90.5, "second", (1, 1, 1))):
        with kit.at(x, y, z, turn=turn):
            cargo.container(kit, by, paint, -1)
    # A shed further to the right and a row of houses behind the street.
    with buildings.both(walls, kit, 41.0, 0.0, 10.0, turn=-90):
        buildings.shed(walls, kit, 15.0, 4.8, 3.0, 18.0, 71, "brick", buildings.WHITEWASH, gates=2,
                       density=6.0)
    kit.coarse = walls.coarse = True
    x = -52.0
    for i, (wide, storeys, by, brick) in enumerate((
            (9.5, 3, "wall", False), (8.0, 4, "wall_2", False), (10.5, 3, "own", True),
            (9.0, 3, "wall", False), (8.5, 4, "own", True), (11.0, 3, "wall_2", False),
            (9.0, 3, "own", True), (10.0, 4, "wall", False), (9.5, 3, "wall_2", False),
            (9.0, 3, "own", True), (9.5, 4, "wall", False))):
        with buildings.both(walls, kit, x + wide / 2, 0.0, p.FRONT, turn=180):
            buildings.house(walls, kit, wide, storeys, 200 + i, detail=False, shop=i % 3 == 0, by=by,
                            roofed=i % 4 != 3, brick=brick, density=5.0)
        x += wide


def build():
    """All kits with the set of materials each uses."""
    paving = Kit("Paving", seed=3)
    quay.paving(paving)
    quay_kit, boat_kit = Kit("Quay", seed=5), Kit("Boats", seed=7)
    _along_the_edge(quay_kit)
    _boats(boat_kit)
    cargo_kit = Kit("Cargo", seed=9)
    _cargo(cargo_kit)
    walls, land = Kit("LandWalls", seed=11), Kit("Land", seed=13)
    _land(walls, land)
    far_walls, far = Kit("ShoreWalls", seed=15), Kit("Shore", seed=17)
    far_walls.coarse = far.coarse = True
    shore.quay_wall(far_walls, far)
    shore.fleet(far)
    shore.sheds(far_walls, far)
    shore.cranes(far)
    shore.sides(far_walls, far)
    # Too far behind to be seen in the water.
    town_walls, town = Kit("TownWalls", seed=19), Kit("Town", seed=21)
    town_walls.coarse = town.coarse = True
    shore.town(town_walls, town)
    shore.behind(town_walls, town)
    return [(paving, "ground"), (quay_kit, "things"), (boat_kit, "things"), (cargo_kit, "things"),
            (walls, "ground"), (land, "things"), (far_walls, "ground"), (far, "things"),
            (town_walls, "ground"), (town, "things")]


## Kits that throw no shadow in the evening: the sun is so low that the
## buildings would shade a pitch the match shows in the sun.
TALL = ("Land", "LandWalls")


def extras():
    """What a ground may have more or less of, each around its own origin:
    for the bake they are set down far from each other."""
    made = []
    for name, make in (("Bench", buildings.bench), ("Car", car.car), ("Van", car.van),
                       ("Crane", buildings.crane)):
        kit = Kit(name, seed=31)
        make(kit)
        made.append(kit)
    return made


def growing():
    """Trees: pairs of wood and leaves. Their light needs no bake."""
    made = []
    for name, make in (("Tree", trees.broadleaf_tree), ("Fir", trees.fir_tree), ("FarTree", trees.far_tree)):
        wood, leaves = Kit(name + "Wood", seed=41), Kit(name + "Leaves", seed=43)
        make(wood, leaves)
        made.append((wood, leaves))
    return made


def stand_ins():
    """What throws light and shadow without being part of the harbour: the
    pitch, its boards, the water."""
    made = []

    def plate(name, x0, x1, z0, z1, y, colour):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(x0, -z1, y), (x1, -z1, y), (x1, -z0, y), (x0, -z0, y)], [],
                         [(0, 1, 2, 3)])
        layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
        layer.data.foreach_set("color", [*colour, 1.0])
        thing = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        made.append(thing)

    plate("pitch", -p.CAGE_X, p.CAGE_X, -p.CAGE_Z, p.CAGE_Z, 0.0, (0.2, 0.23, 0.27))
    plate("water", -420.0, 420.0, p.FAR_EDGE, p.EDGE + 0.1, p.WATER, (0.03, 0.05, 0.05))
    return made
