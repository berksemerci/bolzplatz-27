# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the canal together: which thing stands where. Imported by build.py."""
import math

import bpy
import numpy as np

import afloat
import ashore
import buildings as b
import cargo
import fronts
import quay
import spots as p
from kit import Kit

RED, GREEN, BLUE = (0.6, 0.2, 0.17), (0.2, 0.36, 0.29), (0.2, 0.31, 0.45)
CREAM = afloat.CREAM

## Where lanterns stand: x and z.
LANTERNS = [(-26.0, -20.0), (-9.0, -20.0), (1.6, -20.0), (12.6, -20.0), (25.6, -20.0),
            (-22.0, -33.2), (-8.4, -33.2), (6.0, -33.2), (16.4, -33.2), (27.6, -33.2), (-50.0, -33.2), (50.0, -33.2)]
STREET_LAMPS = [(-39.2, -8.0, -90), (-39.2, 8.0, -90), (39.2, -8.0, 90), (39.2, 8.0, 90),
                (-27.0, 26.9, 180), (27.0, 26.9, 180), (-46.0, 26.9, 180), (46.0, 26.9, 180)]


def lamps():
    """Where light comes from at night: a place and how strong."""
    out = [((x, 3.42, z), 0.62) for x, z in LANTERNS]
    for x, z, turn in STREET_LAMPS:
        a = math.radians(turn)
        out.append(((x - math.sin(a) * -1.1, 4.5, z + math.cos(a) * 1.1), 0.9))
    # What comes out of the café and the shops.
    for x in (-19.5, 4.0, 9.0, 20.0):
        out.append(((x, 2.5, p.FAR_FRONT + 0.7), 0.4))
    out.append(((p.BRIDGE_X, 3.4, (p.EDGE + p.FAR_EDGE) / 2 - 2.0), 0.3))
    return out


def _boats(kit):
    """Those moored on this side, then those on the other."""
    near, away = p.EDGE - 1.42, p.FAR_EDGE + 1.42
    for x, z, turn, options in (
            (-1.6, near, 0, dict(length=15.0, windows=4, rounds=3, load=(("pots", 0.2), ("pole", 0.5),
                                                                         ("logs", 0.78)))),
            (20.8, near, 180, dict(length=13.0, paint=(GREEN, "own"), roof=((0.36, 0.42, 0.38), "own"), windows=2,
                                   rounds=4,
                                   load=(("bicycle", 0.32), ("box", 0.62), ("coil", 0.85)))),
            (-24.0, near, 0, dict(length=11.5, paint=(BLUE, "own"), trim=((0.86, 0.68, 0.3), "own"),
                                  roof=((0.74, 0.72, 0.66), "own"),
                                  windows=2, rounds=2, load=(("logs", 0.25), ("pots", 0.6)))),
            (9.6, away, 180, dict(length=14.0, paint=(RED, "own"), roof=((0.24, 0.3, 0.28), "own"), windows=3,
                                  rounds=3,
                                  load=(("box", 0.25), ("pots", 0.55), ("coil", 0.8)))),
            (-24.6, away, 0, dict(length=12.5, paint=(CREAM, "own"), trim=((1, 1, 1), "accent"),
                                  roof=((0.7, 0.68, 0.62), "own"),
                                  windows=3, rounds=2, load=(("pole", 0.45), ("pots", 0.75)))),
            (24.6, away, 0, dict(length=12.0, paint=((0.3, 0.33, 0.36), "own"), windows=2, rounds=3,
                                 load=(("bicycle", 0.4), ("logs", 0.7))))):
        with kit.at(x, p.WATER, z, turn=turn):
            afloat.narrow_boat(kit, **options)
        kit.density = 0.0
        # Lines ashore.
        s = 1 if z == near else -1
        bank = p.EDGE + 0.75 if z == near else p.FAR_EDGE - 0.75
        long = options["length"] / 2
        for e in (-1, 1):
            foot = (x + e * (long + 0.7), 0.3, bank)
            kit.rope(quay.hang((x + e * (long - 0.7), p.WATER + 0.85, z + s * 0.6), foot, 0.1, 9), 0.016)
    with kit.at(14.6, p.WATER, away + 2.5, turn=8):
        import boats
        boats.rowing_boat(kit, "third")


def _water_life(kit):
    kit.density = 0.0
    for x, z, wide in ((-7.4, p.FAR_EDGE + 0.3, 2.0), (-5.6, p.FAR_EDGE + 0.28, 1.3), (30.0, p.FAR_EDGE + 0.4, 1.7),
                       (12.0, p.EDGE - 0.3, 1.5), (-15.9, p.EDGE - 0.25, 1.1), (17.4, p.FAR_EDGE + 0.26, 1.2)):
        with kit.at(x, p.WATER, z):
            afloat.reeds(kit, wide, round(wide * 34))
    for x, z, wide in ((-6.2, p.FAR_EDGE + 1.35, 3.4), (11.0, p.EDGE - 1.3, 2.8), (18.2, p.FAR_EDGE + 1.2, 2.2),
                       (-17.4, p.EDGE - 1.2, 1.8)):
        with kit.at(x, p.WATER, z):
            afloat.lilies(kit, wide, 1.3, round(wide * 8))
    for x, z, turn, drake in ((2.0, -26.4, 20, True), (2.7, -27.0, 35, False), (1.2, -27.2, 5, False),
                              (13.4, -24.2, 160, True),
                              (-8.6, -28.0, -30, False), (-19.0, -26.6, 190, True), (-19.8, -26.0, 175, False)):
        with kit.at(x, p.WATER, z):
            afloat.duck(kit, turn, drake)
    for k in range(4):
        with kit.at(3.3 + k * 0.3, p.WATER, -27.5 - 0.12 * (k % 2)):
            afloat.duck(kit, 30, False, 0.5)
    for x, z, turn in ((7.0, -26.2, 200), (8.3, -26.9, 185), (-10.4, -25.0, 80)):
        with kit.at(x, p.WATER, z):
            afloat.swan(kit, turn)


def _towpath(kit):
    """What stands on the other bank: it is seen in the water too."""
    kit.density = 0.0
    for x, z in LANTERNS:
        if z < p.FAR_EDGE:
            with kit.at(x, 0.0, z):
                ashore.lantern(kit)
    _bollards(kit, p.FAR_EDGE - 0.75, ((9.6, 7.0), (-24.6, 6.25), (24.6, 6.0)))
    ashore.railing(kit, -11.2, 1.2, p.FAR_EDGE - 0.3)
    ashore.railing(kit, 17.6, 18.4, p.FAR_EDGE - 0.3)
    # The café: tables under sunshades, a board, small trees.
    for x, z, shade in ((1.0, -35.5, True), (3.7, -35.1, True), (6.6, -35.5, True), (2.4, -36.6, False),
                        (5.3, -36.5, False),
                        (8.5, -36.3, False)):
        with kit.at(x, 0.02, z, turn=x * 40):
            ashore.table(kit, ((1, 1, 1), "accent") if not shade else ((0.72, 0.55, 0.38), "own"),
                         (10, 135, 250) if shade else (90, 265))
        if shade:
            with kit.at(x, 0.02, z, turn=x * 25):
                ashore.parasol(kit)
    with kit.at(-0.8, 0.0, -36.2, turn=14):
        ashore.board(kit)
    for x in (-0.4, 9.7, 13.4, -17.6, -21.6):
        with kit.at(x, 0.05, p.FAR_FRONT + 0.75):
            ashore.tub(kit)
    # Crates in front of the baker's and the book shop.
    for x, turn in ((18.4, 4), (19.5, -3), (20.6, 2)):
        with kit.at(x, 0.05, p.FAR_FRONT + 0.7, turn=turn):
            cargo.crate(kit, (0.9, 0.5, 0.6), 1.0, lid=False)
            with kit.at(0.0, 0.38, 0.0):
                fronts.blooms(kit, 0.75, 14, None)
    _bicycles(kit, ((-6.2, -33.0, 4), (-5.3, -33.05, -3), (-3.0, -33.0, 182), (18.0, -33.1, 6)))
    with kit.at(-11.0, 0.0, -36.6):
        cargo.bin_(kit)


def _bollards(kit, z, boats):
    """For the lines of the boats: the middle of each and half its length."""
    for x, long in boats:
        for e in (-1, 1):
            with kit.at(x + e * (long + 0.7), 0.0, z, scale=0.78):
                quay.bollard(kit, 1)


def _bicycles(kit, places):
    for x, z, turn in places:
        with kit.at(x, 0.0, z, turn=turn, tilt=5):
            paint = [((0.2, 0.24, 0.24), "own"), ((1, 1, 1), "accent"), ((0.62, 0.7, 0.68), "own"),
                     (RED, "own")][int(abs(x) * 10) % 4]
            afloat.bicycle(kit, *paint, basket=int(abs(x)) % 2 == 0)


def _bank(kit):
    """What stands on our bank and around the cage."""
    ashore.edging(kit)
    kit.density = 0.0
    for x, z in LANTERNS:
        if z > p.EDGE:
            with kit.at(x, 0.0, z):
                ashore.lantern(kit)
    for x, z, turn in STREET_LAMPS:
        with kit.at(x, 0.0, z, turn=turn):
            quay.lamp(kit)
    _bollards(kit, p.EDGE + 0.75, ((-1.6, 7.5), (20.8, 6.5), (-24.0, 5.75)))
    # Railings where no boat lies.
    ashore.railing(kit, -11.4, -9.6, p.EDGE + 0.3)
    ashore.railing(kit, 7.2, 13.0, p.EDGE + 0.3)
    _bicycles(kit, ((11.8, -20.4, -4), (8.0, -20.35, 184), (26.9, 13.9, 92), (-26.7, 13.2, -86)))
    with kit.at(-24.4, 0.0, -14.2, turn=20):
        ashore.post_box(kit)
    with kit.at(15.6, 0.0, -20.2, turn=180):
        cargo.life_ring(kit)
    for x, z in ((-20.5, -14.3), (17.6, -14.3), (-25.0, 16.8), (25.0, 16.8)):
        with kit.at(x, 0.0, z):
            cargo.bin_(kit)
    # Low flowers on the near side of the cage.
    for x in (-19.0, -7.0, 7.0, 19.0):
        with kit.at(x, 0.0, 18.4):
            kit.use("concrete", (0.82, 0.8, 0.75))
            kit.box((-0.9, -0.05, -0.3), (0.9, 0.42, 0.3), 0.03, 0)
            for z in (-0.12, 0.12):
                with kit.at(0.0, 0.2, z):
                    fronts.blooms(kit, 1.6, 16, None)


def _fronts(walls, kit):
    """The row across the canal: what one sees of the town in a match."""
    with b.both(walls, kit, 0.0, 0.0, p.FAR_FRONT):
        fronts.row(walls, kit, -30.6, 30.6, 300, density=9.0, shops=((2, "book"), (4, "bread"), (5, "cup"),
                                                                     (8, "bread")))


def _land(walls, kit):
    """The houses on our side: at both ends and behind the near street."""
    for s, seed, first in ((-1, 320, 3), (1, 340, 7)):
        with b.both(walls, kit, s * p.SIDE_FRONT, 0.0, 0.0, turn=-90 * s):
            fronts.row(walls, kit, -14.0, 19.0, seed, flat=True, density=6.0, shops=((2, "bread"),), first=first)
    kit.coarse = walls.coarse = True
    with b.both(walls, kit, 0.0, 0.0, p.NEAR_FRONT, turn=180):
        fronts.row(walls, kit, -54.0, 54.0, 360, near=False, density=3.2, shops=((3, "cup"), (9, "book"),
                                                                                 (14, "bread")), first=1)


def _town(walls, kit):
    """The banks past the bridges and the roofs behind the first row."""
    kit.coarse = walls.coarse = True
    for x0, x1, seed in ((-84.0, -41.0, 400), (41.0, 84.0, 420)):
        with b.both(walls, kit, 0.0, 0.0, p.FAR_FRONT):
            fronts.row(walls, kit, x0, x1, seed, near=False, density=2.2, first=2)
    # On our side past the ends, looking at the water.
    for x0, x1, seed in ((54.0, 80.0, 440), (-80.0, -54.0, 460)):
        with b.both(walls, kit, 0.0, 0.0, p.EDGE + 6.0, turn=180):
            fronts.row(walls, kit, x0, x1, seed, near=False, density=1.2, first=5)
    with b.both(walls, kit, 0.0, 0.0, -66.0):
        fronts.row(walls, kit, -56.0, 56.0, 480, near=False, density=1.6, storeys=(4, 5), first=4, deep=9.0,
                   hidden=True)
    for s in (-1, 1):
        with b.both(walls, kit, s * 128.0, 0.0, -27.0, turn=-90 * s):
            fronts.row(walls, kit, -20.0, 20.0, 500 + s, near=False, density=1.0, storeys=(4, 5))
    with b.both(walls, kit, 21.0, 0.0, -86.0):
        b.spire(walls, kit, 34.0)


def build():
    """All kits with the set of materials each uses."""
    paving = Kit("Paving", seed=3)
    ashore.ground(paving)
    bank_walls, afloat_kit = Kit("BankWalls", seed=5), Kit("Boats", seed=7)
    # The stones on our side: they are not seen in the water.
    edge = Kit("EdgeWalls", seed=6)
    ashore.quays(bank_walls, edge, afloat_kit)
    for s in (-1, 1):
        ashore.road_bridge(bank_walls, afloat_kit, *sorted((s * p.STREET[0], s * p.STREET[1])))
    with afloat_kit.at(p.BRIDGE_X, 0.0, (p.EDGE + p.FAR_EDGE) / 2):
        ashore.drawbridge(afloat_kit)
    _boats(afloat_kit)
    _water_life(afloat_kit)
    bank, towpath = Kit("Bank", seed=9), Kit("Towpath", seed=8)
    _bank(bank)
    _towpath(towpath)
    front_walls, front = Kit("FrontWalls", seed=11), Kit("Front", seed=13)
    front.asleep = 0.4
    _fronts(front_walls, front)
    land_walls, land = Kit("LandWalls", seed=15), Kit("Land", seed=17)
    land.asleep = 0.5
    _land(land_walls, land)
    town_walls, town = Kit("TownWalls", seed=19), Kit("Town", seed=21)
    town.asleep = 0.62
    _town(town_walls, town)
    return [(paving, "ground"), (bank_walls, "ground"), (edge, "ground"), (afloat_kit, "things"), (bank, "things"),
            (towpath, "things"), (front_walls, "ground"),
            (front, "things"), (land_walls, "ground"), (land, "things"), (town_walls, "ground"), (town, "things")]


## Kits that throw no shadow in the evening, when the sun is so low that they
## would shade a pitch the match shows in the sun.
TALL = ("Land", "LandWalls", "Town", "TownWalls")


def stand_ins():
    """What throws light and shadow without being part of the canal: the pitch
    and the water."""
    made = []
    for name, x0, x1, z0, z1, y, colour in (
            ("pitch", -p.CAGE_X, p.CAGE_X, -p.CAGE_Z, p.CAGE_Z, 0.0, (0.3, 0.12, 0.08)),
            ("water", -p.REACH, p.REACH, p.FAR_EDGE, p.EDGE, p.WATER, (0.03, 0.05, 0.05))):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(x0, -z1, y), (x1, -z1, y), (x1, -z0, y), (x0, -z0, y)], [], [(0, 1, 2, 3)])
        layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
        layer.data.foreach_set("color", [*colour, 1.0])
        thing = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        made.append(thing)
    return made


def tufts():
    """Where grass and flowers grow, for the game: x and z in centimetres, a
    turn in degrees, a size and a tone in percent."""
    rng = np.random.default_rng(77)
    found = {"Grass": [], "Tall": [], "Weed": [], "Dandelion": [], "Daisy": []}

    def put(kind, x, z, low=70, high=120):
        found[kind].append([round(x * 100), round(z * 100), int(rng.integers(0, 360)), int(rng.integers(low, high)),
                            int(rng.integers(0, 100))])

    lawns = []
    at = -p.ISLAND
    for a, c in (*p.WAYS, (p.ISLAND, p.ISLAND)):
        lawns.append((at, a, *p.VERGE))
        at = c
    for s in (-1, 1):
        lawns.append((*sorted((s * p.LAWN_X[0], s * p.LAWN_X[1])), *p.LAWN_Z))
    for x0, x1, z0, z1 in lawns:
        area = (x1 - x0) * (z1 - z0)
        for _ in range(round(area * 2.3)):
            put("Grass", rng.uniform(x0 + 0.1, x1 - 0.1), rng.uniform(z0 + 0.1, z1 - 0.1), 55, 100)
        # It grows longer where the mower does not reach.
        for _ in range(round((x1 - x0) * 2.2)):
            put("Grass", rng.uniform(x0 + 0.1, x1 - 0.1),
                (z0 if rng.random() < 0.5 else z1) + rng.uniform(-0.12, 0.12), 80, 130)
        for _ in range(round((z1 - z0) * 2.2)):
            put("Grass", (x0 if rng.random() < 0.5 else x1) + rng.uniform(-0.12, 0.12),
                rng.uniform(z0 + 0.1, z1 - 0.1), 80, 130)
        for kind, share in (("Daisy", 0.35), ("Dandelion", 0.13)):
            for _ in range(round(area * share)):
                put(kind, rng.uniform(x0 + 0.2, x1 - 0.2), rng.uniform(z0 + 0.2, z1 - 0.2))
    # Weeds in the joints behind the coping and along the fence.
    for _ in range(90):
        put("Grass", rng.uniform(-30.0, 30.0), p.EDGE + 0.62 + rng.uniform(-0.05, 0.12), 60, 125)
    for _ in range(16):
        put("Tall", rng.uniform(-30.0, 30.0), p.EDGE + 0.68, 60, 100)
        put("Weed", rng.uniform(-30.0, 30.0), p.EDGE + 0.8 + rng.uniform(0.0, 0.2), 60, 110)
    return found
