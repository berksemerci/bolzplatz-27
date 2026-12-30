# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the streets of terraced houses together: which thing stands where.
Imported by build.py."""
import math

import bpy
import numpy as np

import afloat
import ashore
import buildings as b
import cargo
import green
import homes
import junk
import lanes as p
import mill
import quay
from kit import Kit

CURB = p.FAR - p.STREET
## Where lanterns stand: x and z.
LANTERNS = [(-12.6, CURB - 0.5), (0.6, CURB - 0.5), (13.6, CURB - 0.5), (26.4, CURB - 0.5), (-28.4, CURB - 0.5),
            (-41.5, CURB - 0.5), (41.5, CURB - 0.5), (58.0, CURB - 0.5), (-58.0, CURB - 0.5),
            (-2.6, p.FAR + 1.1), (-24.0, p.FAR + 1.1), (18.4, p.FAR + 1.1),
            (-29.9, p.NEAR - 1.5), (29.9, p.NEAR - 1.5)]
LANTERNS += [(s * (p.EAST + p.STREET + 0.5), z) for s in (-1, 1) for z in (-14.0, 0.5, 14.0)]
LANTERNS += [(s * x, p.NEAR + p.STREET + 1.0) for s in (-1, 1) for x in (27.6, 44.0, 60.0)]
## The two shops of the far row, by their number in it.
BAKER, TEA = 3, 6


def lamps():
    """Where light comes from at night: a place and how strong."""
    out = [((x, 3.42, z), 0.62) for x, z in LANTERNS]
    # What comes out of the baker's, the tea room and the corner shops.
    for x in FAR_ROW[BAKER][5], FAR_ROW[TEA][5]:
        out.append(((x, 2.5, p.FAR_FRONT + 0.8), 0.4))
    return out


## The far row, house by house: width, kind, look, side of the door, more.
def _far_row():
    k = homes.LOOKS
    red = ("brick", "own", b.BRICK[2])
    brown = ("brick", "own", b.BRICK[0])
    accent, green_ = ((1, 1, 1), "accent"), ((0.3, 0.42, 0.36), "own")
    rows = [
        (5.3, "gable", k[0], 1, dict(stripes=True, ends=(-1,), rose=True)),
        (5.2, "bay", red, 1, dict(shutter=None)),
        (5.0, "dormer", k[2], -1, dict(shutter=accent)),
        (6.8, "gable", k[0], 1, dict(shop="bread", stripes=True)),
        (5.1, "plain", k[3], -1, dict(shutter=green_, rose=True)),
        (5.3, "bay", k[2], 1, dict()),
        (6.0, "dormer", brown, -1, dict(shop="cup")),
        (4.9, "plain", k[4], 1, dict(shutter=accent, ends=(1,)))]
    whole = sum(one[0] for one in rows)
    grow = (p.INNER - p.PLOT[1]) / whole
    x, out = p.PLOT[1], []
    for wide, *rest in rows:
        out.append((wide * grow, *rest, x + wide * grow / 2))
        x += wide * grow
    return out


FAR_ROW = _far_row()


def _front(walls, kit):
    """The row across the far street: what one sees of the town in a match."""
    for i, (wide, kind, look, side, more, x) in enumerate(FAR_ROW):
        with b.both(walls, kit, x, 0.0, p.FAR_FRONT):
            door_x = homes.house(walls, kit, wide, 700 + i, kind, look, side, density=9.0, **more)
            if "shop" not in more:
                homes.garden(walls, kit, wide, door_x, 700 + i, look=look, edge=i == len(FAR_ROW) - 1)


def _walk(kit):
    """What stands on the pavement in front of it."""
    kit.density = 0.0
    baker, tea = FAR_ROW[BAKER][5], FAR_ROW[TEA][5]
    z = p.FAR_FRONT
    with kit.at(baker - 1.2, 0.02, z + 1.5):
        green.bread_table(kit)
    with kit.at(baker + 3.0, 0.02, z + 2.3, turn=-16):
        ashore.board(kit)
    with kit.at(baker - 3.4, 0.02, z + 2.4, turn=196):
        cargo.handcart(kit)
    for x in (baker + 1.05, baker + 3.1):
        with kit.at(x, 0.02, z + 0.62):
            ashore.tub(kit)
    for x, dz, shade in ((tea - 0.6, 2.3, True), (tea + 1.9, 2.0, False)):
        with kit.at(x, 0.02, z + dz, turn=x * 40):
            ashore.table(kit, ((0.72, 0.55, 0.38), "own"), (10, 135, 250) if shade else (90, 265))
        if shade:
            with kit.at(x, 0.02, z + dz, turn=20):
                ashore.parasol(kit)
    with kit.at(tea - 2.9, 0.02, z + 1.9, turn=14):
        ashore.board(kit)
    with kit.at(tea + 2.6, 0.02, z + 0.6):
        ashore.tub(kit)
    with kit.at(-7.9, 0.02, z + 2.5, turn=8):
        green.scooter(kit)
    for x in (-3.8, 10.2, 24.6):
        with kit.at(x, 0.02, z + 1.95):
            green.bin_out(kit)
    with kit.at(-15.6, 0.02, CURB - 0.7, turn=10):
        ashore.post_box(kit)
    for x, dz, turn in ((8.2, 1.95, 4), (22.6, 1.95, 182), (-10.6, 1.95, -3)):
        with kit.at(x, 0.02, z + dz, turn=turn, tilt=-6):
            afloat.bicycle(kit, *[((1, 1, 1), "accent"), ((0.2, 0.24, 0.24), "own"),
                                  ((0.62, 0.7, 0.68), "own")][int(abs(x)) % 3], basket=int(abs(x)) % 2 == 0)


def _green(kit):
    green.edging(kit)
    kit.density = 0.0
    for x, z in LANTERNS:
        with kit.at(x, 0.0, z):
            ashore.lantern(kit)
    with kit.at(-27.4, 0.0, -14.6):
        green.pump(kit)
    with kit.at(27.6, 0.0, -14.2, turn=30):
        green.finger_post(kit)
    green.beds(kit)
    for x, z in ((-20.6, -15.6), (17.6, -15.6), (-26.6, 14.4), (26.6, 14.4)):
        with kit.at(x, 0.0, z):
            cargo.bin_(kit)
    for x, z, turn in ((11.4, -15.9, 3), (-11.0, -15.9, 184), (24.2, 9.4, 92)):
        with kit.at(x, 0.0, z, turn=turn, tilt=5):
            afloat.bicycle(kit, *[((0.2, 0.24, 0.24), "own"), ((1, 1, 1), "accent")][int(abs(x)) % 2])
    # Bushes at the ends of the plot and roses on its wall.
    for x, z, size, tone in ((p.PLOT[0] + 1.3, -32.0, 0.62, 0), (p.PLOT[1] - 1.4, -32.0, 0.55, 1),
                             (p.PLOT[0] + 1.4, -45.8, 0.9, None), (p.PLOT[1] - 1.8, -45.9, 0.8, None),
                             (p.PLOT[1] - 1.5, -41.5, 0.7, 2)):
        with kit.at(x, 0.0, z):
            homes.bush(kit, size, homes.ROSES[tone] if tone is not None else None, 26)
    for x0, x1 in ((p.PLOT[0] + 0.8, p.MILL[0] - 2.4), (p.MILL[0] + 2.4, p.PLOT[1] - 0.9)):
        with kit.at((x0 + x1) / 2, 0.0, p.FAR_FRONT + 0.9):
            homes.bed(kit, x1 - x0, 0.45, 0.32)
    # Somebody watches from the wall.
    with kit.at(-4.6, 0.65, p.FAR + p.WALL_IN, turn=12):
        junk.cat(kit)


def _sides(walls, kit):
    """The rows at both ends, looking at the pitch, and the ends of the far
    street's next blocks."""
    long = (p.FAR + p.PAVEMENT, p.NEAR - p.PAVEMENT)
    for s, seed, first in ((-1, 720, 2), (1, 740, 5)):
        with b.both(walls, kit, s * p.SIDE_FRONT, 0.0, 0.0, turn=-90 * s):
            a, c = long if s > 0 else (-long[1], -long[0])
            homes.row(walls, kit, a, c, seed, flat=True, density=6.0, first=first,
                      shops=((0 if s < 0 else 6, "book"),))


def _town(walls, kit):
    """The streets further on: the same houses with less to them."""
    kit.coarse = walls.coarse = True
    block = p.OUTER - p.BEYOND
    for s, seed in ((-1, 760), (1, 770)):
        x0, x1 = sorted((s * p.BEYOND, s * p.OUTER))
        with b.both(walls, kit, 0.0, 0.0, p.FAR_FRONT):
            homes.row(walls, kit, x0, x1, seed, near=False, density=3.0, first=1)
        with b.both(walls, kit, 0.0, 0.0, p.NEAR_FRONT, turn=180):
            homes.row(walls, kit, x0, x1, seed + 5, near=False, density=1.5, first=4)
        # Back to back with the rows at the ends.
        with b.both(walls, kit, s * p.SECOND_SIDE, 0.0, 0.0, turn=90 * s):
            homes.row(walls, kit, -18.0, 18.0, seed + 40, near=False, density=1.0, hidden=True, gardens=False)
        with b.both(walls, kit, 0.0, 0.0, p.THIRD):
            homes.row(walls, kit, x0, x0 + block, seed + 50, near=False, density=1.0, hidden=True, gardens=False)
    with b.both(walls, kit, 0.0, 0.0, p.NEAR_FRONT, turn=180):
        homes.row(walls, kit, -p.INNER, p.INNER, 780, near=False, density=3.0, first=3,
                  shops=((2, "bread"), (8, "cup")))
    with b.both(walls, kit, 0.0, 0.0, p.SECOND, turn=180):
        homes.row(walls, kit, -p.INNER, p.INNER, 790, near=False, density=2.0, hidden=True, gardens=False)
    with b.both(walls, kit, 0.0, 0.0, p.THIRD):
        homes.row(walls, kit, -p.INNER, p.INNER, 800, near=False, density=1.0, hidden=True, gardens=False)
    # Walls along the alley behind the first row.
    with walls.light(1.0):
        walls.use("brick", b.BRICK[1])
        z = p.FAR_FRONT - p.DEEP - p.YARD
        walls.box((p.PLOT[1], 0.0, z), (p.INNER, 1.7, z + 0.2), 0.0, 0)
        for one in FAR_ROW[:-1]:
            x = one[5] + one[0] / 2
            walls.box((x - 0.08, 0.0, z), (x + 0.08, 1.6, p.FAR_FRONT - p.DEEP), 0.0, 2)
    with b.both(walls, kit, 47.0, 0.0, -118.0):
        b.spire(walls, kit, 34.0)


def build():
    """All kits with the set of materials each uses."""
    paving = Kit("Paving", seed=3)
    green.ground(paving)
    green.plot(paving)
    green_walls, things = Kit("GreenWalls", seed=5), Kit("Green", seed=7)
    green.walls_of_green(green_walls)
    _green(things)
    front_walls, front = Kit("FrontWalls", seed=11), Kit("Front", seed=13)
    front.asleep = 0.35
    _front(front_walls, front)
    _walk(front)
    side_walls, side = Kit("SideWalls", seed=15), Kit("Side", seed=17)
    side.asleep = 0.5
    _sides(side_walls, side)
    town_walls, town = Kit("TownWalls", seed=19), Kit("Town", seed=21)
    town.asleep = 0.6
    _town(town_walls, town)
    return [(paving, "ground"), (green_walls, "ground"), (things, "things"), (front_walls, "ground"),
            (front, "things"),
            (side_walls, "ground"), (side, "things"), (town_walls, "ground"), (town, "things")]


## Kits that throw no shadow in the evening, when the sun is so low that they
## would shade a pitch the match shows in the sun.
TALL = ("Side", "SideWalls", "Town", "TownWalls")


def mill_kits():
    """The mill, which only some of these grounds have, and its sails."""
    tower, sails = Kit("Mill", seed=31), Kit("Sails", seed=33)
    tower.asleep = 0.3
    mill.tower(tower)
    mill.sails(sails)
    return [tower, sails]


def mill_lamps():
    """The lamps near the mill, as seen from its foot, and the one over its
    door."""
    x, z = p.MILL
    near = [((at[0] - x, at[1], at[2] - z), power) for at, power in lamps()
            if math.hypot(at[0] - x, at[2] - z) < 40.0]
    return near + [((0.0, 2.7, mill.FOOT + 0.6), 0.25)]


def stand_ins():
    """What throws light without being part of the streets: the pitch."""
    mesh = bpy.data.meshes.new("pitch")
    x, z = p.CAGE_X, p.CAGE_Z
    mesh.from_pydata([(-x, -z, 0.0), (x, -z, 0.0), (x, z, 0.0), (-x, z, 0.0)], [], [(0, 1, 2, 3)])
    layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
    layer.data.foreach_set("color", [0.12, 0.24, 0.07, 1.0])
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

    lawns = [(s * x0, s * x1, z0, z1) if s > 0 else (-x1, -x0, z0, z1) for s in (-1, 1) for x0, x1, z0, z1 in p.LAWNS]
    plot = (p.PLOT[0] + 0.5, p.PLOT[1] - 0.5, p.FAR_FRONT - 8.5, p.FAR_FRONT + 1.2)
    for x0, x1, z0, z1 in (*lawns, plot):
        area = (x1 - x0) * (z1 - z0)
        for _ in range(round(area * (2.0 if z1 > p.FAR else 1.2))):
            put("Grass", rng.uniform(x0 + 0.1, x1 - 0.1), rng.uniform(z0 + 0.1, z1 - 0.1), 55, 100)
        # It grows longer where the mower does not reach.
        for _ in range(round((x1 - x0) * 2.2)):
            put("Grass", rng.uniform(x0 + 0.1, x1 - 0.1),
                (z0 if rng.random() < 0.5 else z1) + rng.uniform(-0.1, 0.1), 80, 130)
        for _ in range(round((z1 - z0) * 2.2)):
            put("Grass", (x0 if rng.random() < 0.5 else x1) + rng.uniform(-0.1, 0.1),
                rng.uniform(z0 + 0.1, z1 - 0.1), 80, 130)
        for kind, share in (("Daisy", 0.4), ("Dandelion", 0.12)):
            for _ in range(round(area * share)):
                put(kind, rng.uniform(x0 + 0.2, x1 - 0.2), rng.uniform(z0 + 0.2, z1 - 0.2))
    x, z = p.MILL
    for kind in found:
        found[kind] = [t for t in found[kind] if math.hypot(t[0] / 100 - x, t[1] / 100 - z) > 5.7
                       and not (abs(t[0] / 100 - x) < 1.4 and z < t[1] / 100 < p.FAR)]
    # Along the foot of the walls of the green.
    for _ in range(110):
        x = rng.uniform(3.0, 29.0) * (1 if rng.random() < 0.5 else -1)
        put("Grass", x, p.FAR + p.WALL_IN + 0.2 + rng.uniform(-0.04, 0.08), 60, 125)
    for _ in range(14):
        x = rng.uniform(3.0, 29.0) * (1 if rng.random() < 0.5 else -1)
        put("Tall", x, p.FAR + p.WALL_IN + 0.25, 50, 85)
        put("Weed", rng.uniform(-29.0, 29.0), p.FAR + p.WALL_IN - 0.24, 60, 110)
    return found
