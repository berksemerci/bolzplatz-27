# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the works yard together: which thing stands where. Imported by
build.py."""
import bpy
import numpy as np

import afloat
import buildings as b
import cargo
import junk
import works_ground
import works_halls
import works_inside
import works_plan as p
import works_sets
import works_things as t
from kit import Kit

## How high the eaves of the gabled halls are.
EAVE = 4.75
BAY = (p.HALL[1] - p.HALL[0]) / 3
GABLES = [(p.HALL[0] + BAY * (i + 0.5), kind) for i, kind in enumerate(("doors", "open", "window"))]
GATE_X = (p.LANE[0] + 1.1, p.LANE[1] - 1.1)
GATE_Z = p.FRONT - 1.4


def lamps():
    """Where light comes from at night: a place and how strong."""
    out = [((x, 4.75, z + (1.05 if x not in (-29.4, 29.4) else 0.0)), 0.75) for x, z in p.LAMPS]
    for x, kind in GABLES:
        if kind == "open":
            out += [((x + at[0], at[1], p.FRONT + at[2]), power) for at, power in works_inside.hall_lamps(EAVE)]
            # The one that shines on the clock.
            out.append(((x, 7.08, p.FRONT + 0.68), 0.3))
        if kind != "window":
            out.append(((x, 4.25, p.FRONT + 0.75), 0.4))
        else:
            out.append(((x + BAY / 2 - 1.35, 3.0, p.FRONT + 0.75), 0.35))
    middle = (p.STORE[0] + p.STORE[1]) / 2
    for share in (0.17, 0.5, 0.83):
        out.append(((p.DOCK_X[0] + (p.DOCK_X[1] - p.DOCK_X[0]) * share, 3.5, p.FRONT + 1.9), 0.3))
    out.append(((middle - 3.4, 3.3, p.FRONT - 1.9), 0.3))
    out.append(((p.STORE[1] - 1.7, 3.2, p.FRONT + 0.75), 0.35))
    for x in GATE_X:
        out.append(((x, 4.25, GATE_Z + 0.5), 0.3))
    saw = (p.SAW[1] - p.SAW[0]) / 4
    out.append(((p.SAW[0] + 2.5 * saw, 3.8, p.FRONT + 0.75), 0.4))
    out.append(((p.LANE[0] - 1.4 + 1.7, 2.1, -27.0), 0.2))
    return out


# --- the yard ---------------------------------------------------------------------------------

def _yard(walls, kit):
    works_ground.track(kit)
    works_ground.drains(kit)
    for x, z in p.LAMPS:
        turn = 0 if abs(x) != 29.4 else (90 if x < 0 else -90)
        with kit.at(x, -0.03, z, turn=turn):
            t.yard_lamp(kit)
    # The gate to the works behind, with the weighbridge before it.
    for i, x in enumerate(GATE_X):
        with b.both(walls, kit, x, -0.03, GATE_Z):
            t.gate_pier(walls, kit)
    for s, x in ((1, GATE_X[0]), (-1, GATE_X[1])):
        with kit.at(x + s * 0.44, 0.0, GATE_Z, turn=s * 74 if s > 0 else 180 - 74):
            t.iron_gate(kit, 3.1)
    for a, c in ((p.LANE[0], GATE_X[0] - 0.4), (GATE_X[1] + 0.4, p.LANE[1])):
        with b.both(walls, kit, 0.0, -0.03, GATE_Z):
            t.low_wall(walls, kit, a, c, 2.5, 4.0)
    with kit.at(-25.3, 0.0, -26.4, turn=90):
        t.weigh_plate(kit, 5.4, 2.6)
    with b.both(walls, kit, p.LANE[0] - 1.4, -0.03, -26.4):
        t.hut(walls, kit)
    # Pipes over the lane and over the open corner.
    with kit.at(0.0, 0.0, -37.5):
        t.pipe_bridge(kit, p.LANE[0] + 0.3, p.LANE[1] - 0.3, 5.4, (p.LANE[0] + 2.2, p.LANE[1] - 2.2), down=0.45)
    with kit.at(0.0, 0.0, -43.5):
        t.pipe_bridge(kit, p.CORNER[0], p.CORNER[1], 4.7, (31.0,))
    with kit.at(36.0, -0.03, -40.6):
        t.tank(kit, 4.4, 1.5, 2.2)
    # A lorry being loaded, the truck that does it.
    with kit.at(18.6, -0.05, -25.4, turn=178):
        t.lorry(kit)
        t.lorry_load(kit)
    with kit.at(24.4, -0.03, -27.4):
        t.pillar_crane(kit, turn=154)
    with kit.at(10.4, -0.03, -26.6, turn=116):
        t.forklift(kit)
        with kit.at(1.62, 0.1, 0.0, turn=90):
            cargo.pallet(kit, 0.9)
            with kit.at(0.0, 0.124, 0.0):
                cargo.crate(kit, (1.05, 0.75, 0.72))
    # Goods on the dock.
    for what, x, z, turn in (("sacks", p.DOCK_X[0] + 0.9, 1.5, 8), ("crates", p.DOCK_X[0] + 3.1, 0.9, 4),
                             ("barrels", p.DOCK_X[0] + 7.5, 1.0, 20), ("crates", p.DOCK_X[0] + 9.3, 1.2, 94)):
        works_halls.stacked(kit, what, x, p.FRONT + z, turn, p.DOCK)
    with kit.at(1.0, -0.03, p.FRONT + 1.6, turn=164):
        cargo.handcart(kit)
    with kit.at(-18.9, -0.03, p.FRONT + 0.9, turn=84):
        cargo.pallets(kit, 7)
    with kit.at(-3.6, -0.03, p.FRONT + 0.55, turn=3, tilt=-8):
        afloat.bicycle(kit, (0.2, 0.24, 0.24), "own", basket=False)
    for x, z in ((-13.6, p.FRONT + 0.6), (22.9, p.FRONT + 0.6), (-26.0, -15.4), (26.2, -15.2)):
        with kit.at(x, -0.03, z):
            cargo.bin_(kit)
    with kit.at(-34.6, -0.03, p.FRONT + 1.0):
        t.coils(kit)
    with kit.at(-46.0, -0.03, p.FRONT + 1.3, turn=2):
        t.girders(kit, 5.0)
    with kit.at(-22.2, -0.03, -47.0, turn=86):
        t.timber(kit, 4.0, 7, 9)
    with kit.at(35.2, -0.03, 3.0, turn=92):
        t.timber(kit, 4.2, 7, 7)
    with kit.at(35.4, -0.03, -6.4, turn=88):
        t.girders(kit, 4.6)
    with kit.at(-35.2, -0.03, 9.6, turn=90):
        t.coils(kit)
    with kit.at(-35.4, -0.03, -9.4, turn=86):
        cargo.container(kit, "second", (1, 1, 1), 1, detail=False)
    with kit.at(27.2, -0.03, 9.6, turn=14):
        junk.spool(kit)
    with kit.at(-27.0, -0.03, -6.0, turn=40):
        junk.spool(kit)
    with kit.at(12.2, 1.07 - 0.03, p.NEAR, turn=12):
        junk.cat(kit)


def _walls(walls, kit):
    """Walls around the yard: low along the street, high at the corners."""
    with b.both(walls, kit, 0.0, -0.03, p.NEAR):
        t.low_wall(walls, kit, -31.0, 31.0, 1.0, 3.1, 4.0)
    for s in (-1, 1):
        a, c = sorted((s * 31.0, s * p.EAST))
        with b.both(walls, kit, 0.0, -0.03, p.NEAR):
            t.low_wall(walls, kit, a, c, 2.5, 3.5, 2.0)
    # Behind the open corner.
    with b.both(walls, kit, 0.0, -0.03, -47.0):
        t.low_wall(walls, kit, p.CORNER[0], p.CORNER[1], 2.6, 3.5, 4.0)


# --- the workshops ----------------------------------------------------------------------------

def _front(walls, kit):
    z = p.FRONT
    with b.both(walls, kit, (p.SAW[0] + p.SAW[1]) / 2, -0.03, z):
        works_halls.saw_shop(walls, kit, p.SAW[1] - p.SAW[0], tint=(0.82, 0.6, 0.45))
    for i, (x, kind) in enumerate(GABLES):
        with b.both(walls, kit, x, -0.03, z):
            works_halls.gable_hall(walls, kit, BAY, kind)
    for x, s in ((p.HALL[0], -1), (p.HALL[1], 1)):
        with walls.at(x, 0.0, z - 9.5, turn=90 * s), walls.light(3.0):
            b.wall(walls, -9.5, 9.5, -0.03, EAVE, by="third")
    middle = (p.STORE[0] + p.STORE[1]) / 2
    with b.both(walls, kit, middle, -0.03, z):
        works_halls.store(walls, kit, p.STORE[1] - p.STORE[0], p.DOCK, p.DOCK_DEEP,
                          (p.DOCK_X[0] - middle, p.DOCK_X[1] - middle))
    with b.both(walls, kit, (p.FORGE[0] + p.FORGE[1]) / 2, -0.03, z):
        works_halls.long_hall(walls, kit, p.FORGE[1] - p.FORGE[0], 5, 5.6, 2.8, 16.0, 6.0, near=True, doors=(1,),
                              tint=(0.84, 0.66, 0.5))
    with kit.at(p.FORGE[0], -0.03, z - 5.6, turn=-90):
        works_halls.painted_sign(kit, 0.0, 2.1, 5.2, 2.9)


def stack(walls, x, z, high, radius=0.9):
    """A plain chimney."""
    walls.density = 0.0
    with walls.at(x, 0.0, z):
        walls.use("brick", b.BRICK[1])
        walls.turned([(radius * 1.3, 0.0), (radius, high * 0.9), (radius * 1.25, high * 0.92), (radius * 1.25, high),
                      (radius * 0.9, high)], 14)
        walls.use("brick", (0.16, 0.13, 0.12))
        walls.disc(radius * 0.92, high - 0.1, 14)


def _town(walls, kit):
    """The workshops at both ends, more works behind, houses around them."""
    hall = works_halls.long_hall
    for s, z, wide, seed, doors in ((-1, -13.7, 19.0, 11, (1, 4)), (-1, 12.0, 15.0, 12, (2,)),
                                    (1, -12.13, 22.0, 13, (0, 3)),
                                    (1, 9.6, 19.0, 14, (3,))):
        with b.both(walls, kit, s * p.SIDE, -0.03, z, turn=-90 * s):
            hall(walls, kit, wide, seed, 4.9 + 0.25 * (seed % 3), 2.4, 11.0, 4.0, near=True, doors=doors)
    kit.coarse = walls.coarse = True
    for x, z, wide, seed, doors in ((-44.0, -74.0, 24.0, 21, (2,)), (-8.0, -60.0, 24.0, 22, (1, 4)),
                                    (24.0, -58.0, 28.0, 23, (3,)), (4.0, -82.0, 30.0, 24, ()),
                                    (54.0, -62.0, 26.0, 25, (1,)),
                                    (-76.0, -44.0, 26.0, 26, ()), (76.0, -40.0, 26.0, 27, ())):
        with b.both(walls, kit, x, -0.03, z):
            hall(walls, kit, wide, seed, 6.0 + 0.5 * (seed % 3), 2.8, 13.0, 1.6, doors=doors)
    for x, z, wide, seed in ((40.0, -84.0, 26.0, 3), (-76.0, -72.0, 26.0, 3)):
        with b.both(walls, kit, x, -0.03, z):
            works_halls.saw_shop(walls, kit, wide, 4, 5.4, 8.6, 15.0, 1.4, near=False)
    for x, z, high in ((11.0, -75.0, 19.0), (60.0, -78.0, 23.0), (-58.0, -66.0, 17.0)):
        stack(walls, x, z, high)
    # Streets of brick behind it all, and across the road on this side.
    rng = np.random.default_rng(12)
    x, k = -104.0, 0
    while x < 104.0:
        wide = float(rng.uniform(8.0, 11.5))
        with b.both(walls, kit, x + wide / 2, -0.03, -104.0):
            b.house(walls, kit, wide, int(rng.integers(2, 4)), 300 + k, detail=False, depth=9.5,
                    by=["wall", "wall_2"][k % 2], density=1.2, brick=k % 3 != 1, roofed=True)
        x += wide + (0.0 if rng.random() < 0.8 else float(rng.uniform(3.0, 6.0)))
        k += 1
    for i, (x0, x1) in enumerate(((-66.0, -28.4), (-24.6, 13.0), (16.8, 66.0))):
        with b.both(walls, kit, 0.0, 0.02, p.NEAR_FRONT, turn=180):
            works_halls.cottages(walls, kit, x0, x1, i)
        with b.both(walls, kit, 0.0, -0.03, 54.0):
            works_halls.cottages(walls, kit, x0, x1, i + 1, near=False, dense=1.0)
    for s in (-1, 1):
        for i, z in enumerate((-22.0, -8.0, 6.0, 20.0)):
            with b.both(walls, kit, s * 64.0, -0.03, z, turn=-90 * s):
                b.house(walls, kit, 12.0, 2, 500 + i + 10 * s, detail=False, depth=10.0, by="wall", density=1.0,
                        brick=i % 2 == 0)


def build():
    """All kits with the set of materials each uses."""
    paving = Kit("Paving", seed=3)
    works_ground.ground(paving)
    yard_walls, yard = Kit("YardWalls", seed=5), Kit("Yard", seed=7)
    yard.asleep = 0.2
    _yard(yard_walls, yard)
    _walls(yard_walls, yard)
    _front(yard_walls, yard)
    town_walls, town = Kit("TownWalls", seed=19), Kit("Town", seed=21)
    town.asleep = 0.5
    _town(town_walls, town)
    return [(paving, "ground"), (yard_walls, "ground"), (yard, "things"), (town_walls, "ground"),
            (town, "things")]


## Kits that throw no shadow in the evening, when the sun is so low that they
## would shade a pitch the match shows in the sun.
TALL = ("Town", "TownWalls")


def groups():
    """What only some of the yards have, and the goods that stand where the
    game wants them: for tall_kit.make_groups."""
    made = []
    for name, make, near in (("Gas", works_sets.gas, works_sets.gas_lamps()),
                             ("Kiln", works_sets.bricks, works_sets.brick_lamps())):
        walls, kit = Kit(name + "Walls", seed=31), Kit(name, seed=33)
        kit.asleep = 0.1
        make(walls, kit)
        made.append(([(walls, "ground"), (kit, "things")], lamps() + near))
    for name, make in (("Timber", t.timber), ("Drums", t.drums), ("Coils", t.coils)):
        kit = Kit(name, seed=35)
        make(kit)
        made.append(([(kit, "things")], [((0.0, 4.75, 2.6), 0.5)]))
    return made


def stand_ins():
    """What throws light without being part of the yard: the pitch."""
    mesh = bpy.data.meshes.new("pitch")
    x, z = p.CAGE_X, p.CAGE_Z
    mesh.from_pydata([(-x, -z, 0.0), (x, -z, 0.0), (x, z, 0.0), (-x, z, 0.0)], [], [(0, 1, 2, 3)])
    layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
    layer.data.foreach_set("color", [0.13, 0.15, 0.12, 1.0])
    thing = bpy.data.objects.new("pitch", mesh)
    bpy.context.scene.collection.objects.link(thing)
    return [thing]


def tufts():
    """Where grass and weeds grow, for the game: x and z in centimetres, a
    turn in degrees, a size and a tone in percent."""
    rng = np.random.default_rng(91)
    found = {"Grass": [], "Tall": [], "Weed": [], "Dandelion": [], "Daisy": []}

    def put(kind, x, z, low=70, high=120):
        found[kind].append([round(x * 100), round(z * 100), int(rng.integers(0, 360)), int(rng.integers(low, high)),
                            int(rng.integers(0, 100))])

    def along(a, c, at, upright, each, spread=0.12):
        """Weeds along the foot of a wall; `each` is how many to a metre."""
        for _ in range(round((c - a) * each)):
            u, v = rng.uniform(a, c), at + rng.uniform(-spread, spread)
            x, z = (v, u) if upright else (u, v)
            kind = ["Grass", "Grass", "Grass", "Weed", "Weed", "Tall", "Dandelion"][int(rng.integers(0, 7))]
            put(kind, x, z, 45 if kind == "Tall" else 55, 75 if kind == "Tall" else 110)

    # The strip along the street.
    for _ in range(430):
        put("Grass", rng.uniform(-30.8, 30.8), rng.uniform(15.8, 19.1), 55, 100)
    for _ in range(60):
        put("Grass", rng.uniform(-30.8, 30.8), 19.15 + rng.uniform(-0.1, 0.05), 80, 130)
    for kind, count in (("Daisy", 40), ("Dandelion", 26), ("Weed", 14)):
        for _ in range(count):
            put(kind, rng.uniform(-30.6, 30.6), rng.uniform(15.9, 19.0))
    # At the foot of the workshops, but not before their doors.
    z = p.FRONT + 0.17
    saw = (p.SAW[1] - p.SAW[0]) / 4
    for a, c in ((p.SAW[0], p.SAW[0] + 2 * saw + 0.6), (p.SAW[1] - saw, p.SAW[1]), (p.HALL[0], GABLES[0][0] - 2.2),
                 (GABLES[0][0] + 2.2, GABLES[1][0] - 3.9), (GABLES[1][0] + 3.9, GABLES[2][0] + 2.6),
                 (p.DOCK_X[1] + 2.0, p.STORE[1] - 2.4), (p.FORGE[0], p.FORGE[0] + 4.0)):
        along(a, c, z, False, 1.9)
    along(p.DOCK_X[0], p.DOCK_X[1], p.FRONT + p.DOCK_DEEP + 0.15, False, 1.4, 0.06)
    along(p.LANE[0], p.LANE[0] + 1.5, GATE_Z + 0.3, False, 3.0)
    along(p.CORNER[0], p.CORNER[1], -46.6, False, 2.0, 0.25)
    for s in (-1, 1):
        along(-24.0, 19.0, s * (p.SIDE - 0.2), True, 1.2)
        # On the gravel nobody drives over.
        for _ in range(46):
            z = rng.uniform(4.4, 19.0) if s < 0 else rng.uniform(13.4, 19.0)
            put(["Grass", "Weed", "Grass", "Dandelion"][int(rng.integers(0, 4))], s * rng.uniform(31.6, 40.5), z, 50,
                110)
        for _ in range(40):
            put(["Grass", "Weed", "Grass", "Tall"][int(rng.integers(0, 4))], s * rng.uniform(31.6, 50.0),
                rng.uniform(-19.6, -15.0),
                45, 90)
    # Between the sleepers of the track's ends and at the kerb behind the fence.
    along(-31.0, 31.0, -19.92, False, 0.9, 0.08)
    along(-23.0, 23.0, -13.62, False, 0.7, 0.06)
    for kind in found:
        found[kind] = [f for f in found[kind] if not (-1479 < f[1] < -1389 and 270 < abs(f[0]) < 490)]
    return found
