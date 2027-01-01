# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the tram depot together: which thing stands where. Imported by
build.py."""
import math

import bpy
import numpy as np

import afloat
import ashore
import buildings as b
import cargo
import depot_cars as cars
import depot_ground as ground
import depot_halls as halls
import depot_plan as p
import depot_town as town
import depot_yard as yard
import homes
import junk
import quay
import yard as gardens
from kit import Kit

BETWEEN = (p.NEAR_TRACK + p.FAR_TRACK) / 2
MASTS = [-56.0, -41.0, -25.2, -12.2, 0.9, 22.0, 37.5, 55.0]
## Lamps on masts of their own: x, z, turn.
POSTS = [(25.0, -31.4, 90), (-24.4, -30.6, -90), (46.6, -29.0, 0), (-29.6, -13.6, 45), (29.8, -13.6, -45),
         (-25.4, 17.2, 180), (25.4, 17.2, 180), (-24.6, 27.9, 180), (24.6, 27.9, 180), (-46.0, 27.9, 180),
         (46.0, 27.9, 180),
         (-38.9, -2.0, 90), (38.9, -2.0, -90), (-38.9, 12.0, 90), (38.9, 12.0, -90)]
SHELTER = (-17.4, -15.86)
## The cars that stand about: kind, x, z, turn, its number, more.
CARS = [(cars.BOGIES, -13.5, p.NEAR_TRACK, 0, 214, dict(line=7, bow=p.WIRE, lit=True)),
        (cars.TWO_AXLES, 15.6, p.FAR_TRACK, 180, 108, dict(line=3, bow=p.WIRE, lit=True)),
        (cars.TWO_AXLES, 26.7, p.FAR_TRACK, 180, 351, dict(lit=True)),
        (cars.TWO_AXLES, p.gates()[4], -34.3, -90, 112, dict(line=5, bow=3.95, lit=True)),
        (cars.TWO_AXLES, p.gates()[1], -41.6, -90, 95, dict(line=3, bow=3.95)),
        (cars.TWO_AXLES, p.gates()[6], -43.6, -90, 367, dict())]


def _along(x, z, turn, off):
    """A place `off` metres ahead of something that stands at x, z."""
    a = math.radians(turn)
    return x + off * math.cos(a), z - off * math.sin(a)


def indoors():
    """The lamps that burn in the halls and in the cars, as lamps()."""
    out = []
    for i, x in enumerate(p.gates()):
        pair = p.GATES[i // 2 * 2:i // 2 * 2 + 2]
        if any(one != "closed" for one in pair):
            out += [((x + 1.2, 3.72, p.FRONT - 2.2 - k * 11.0 / 2.4), 0.42) for k in range(3)]
            out.append(((x, 3.6, p.FRONT - 0.9), 0.3))
    middle = p.TABLE[0]
    out += [((middle + 1.2, 3.85, p.FRONT - 2.2 - k * 12.0 / 2.4), 0.42) for k in range(3)]
    out.append(((middle, 4.0, p.FRONT - 0.8), 0.4))
    for kind, x, z, turn, _, more in CARS:
        if more.get("lit"):
            reach = kind["length"] / 2 - 1.5
            for t in np.linspace(-1, 1, 4 if kind is cars.BOGIES else 3):
                at = _along(x, z, turn, t * reach)
                out.append(((at[0], cars.HEAD + 0.1, at[1]), 0.14))
    return out


def lamps():
    """Where light comes from at night: a place and how strong."""
    out = indoors()
    for x in MASTS:
        out += [((x, p.WIRE + 0.2, BETWEEN + s * 2.25), 0.42) for s in (-1, 1)]
    for i in range(p.BAYS):
        out.append(((p.SHED + p.BAY * (i + 0.5), p.SPRING - 0.66, p.FRONT + 0.55), 0.26))
    for x in (p.TABLE[0] - 2.9, -27.95):
        out.append(((x, 3.0, p.FRONT + 0.5), 0.22))
    for x, z, turn in POSTS:
        a = math.radians(turn)
        out.append(((x + 0.75 * math.sin(a), 4.5, z + 0.75 * math.cos(a)), 0.5))
    for s in (-1.1, 1.1):
        out.append(((SHELTER[0] + s, 2.42, SHELTER[1]), 0.12))
    # What the canteen throws on the setts.
    for x in (37.6, 40.5, 43.4):
        out.append(((x, 2.5, p.FRONT + 0.7), 0.14))
    return out


def more_light():
    """What shines before it is dark, for depot_dusk: in the evening all lamps,
    those indoors stronger than they are, because one would hardly see them
    beside the sun; by day a little comes down through the roofs of glass."""
    inside = indoors()
    return {"evening": ([(at, power * 2.2) for at, power in inside] + lamps()[len(inside):], 0.7, 1.0),
            "day": (inside, 0.3, 0.045)}


# --- what stands where ------------------------------------------------------------------------

def _cars(kit):
    for kind, x, z, turn, number, more in CARS:
        with kit.at(x, 0.0, z, turn=turn):
            cars.tram(kit, kind, number, **more)
    with kit.at(31.6, 0.0, p.SIDING):
        cars.works_car(kit)
    # One without its wheels hangs in the workshop, its truck before the gate.
    x = p.TABLE[0]
    with kit.at(x, 0.85, p.FRONT - 6.3, turn=-90):
        cars.tram(kit, cars.TWO_AXLES, 101, line=5, wheels=False)
    for dz in (-9.4, -3.2):
        for s in (-1, 1):
            with kit.at(x + s * 1.72, 0.0, p.FRONT + dz, turn=90 + 90 * s):
                yard.jack(kit, 0.85)
    # And one has come to rest for good: a shed for tools at the left end.
    with kit.at(-27.9, -0.28, -5.4, turn=90):
        cars.tram(kit, cars.TWO_AXLES, 17, wheels=False, lower=((0.5, 0.56, 0.44), "own"),
                  upper=((0.82, 0.77, 0.63), "own"))
    for dz in (-3.4, 0.0, 3.4):
        kit.use("timber", (0.42, 0.34, 0.28)).shade(0.15)
        kit.box((-29.0, -0.05, -5.4 + dz - 0.14), (-26.8, 0.22, -5.4 + dz + 0.14), 0.015, 0)


def _stop(kit):
    high = p.STEP
    with kit.at(SHELTER[0], high, SHELTER[1]):
        yard.shelter(kit)
    with kit.at(-13.3, high, -15.6):
        yard.clock(kit)
    with kit.at(-6.5, high, -16.5):
        yard.stop_sign(kit)
    with kit.at(-20.9, high, -16.4):
        yard.stop_sign(kit)
    for x in (-14.1, -7.4):
        with kit.at(x, high, -15.4):
            cargo.bin_(kit)
    with kit.at(-8.6, high, -15.5, turn=8):
        junk.satchel(kit)
    with kit.at(-24.6, 0.0, -15.5, turn=15):
        yard.column(kit)
    with kit.at(-5.05, 0.0, -17.25):
        yard.light_signal(kit)


def _store(kit):
    """What the track gang keeps beside the lane."""
    with kit.at(5.75, 0.0, -16.5):
        yard.cabinet(kit)
    with kit.at(7.5, 0.0, -16.0, turn=4):
        yard.sand_box(kit)
    with kit.at(11.7, 0.0, -16.0, turn=1):
        yard.rail_rack(kit, 5.6, 3)
    for s in (-1, 1):
        kit.use("iron", (0.62, 0.52, 0.45))
        kit.box((15.6, -0.02, -16.0 + s * 0.6 - 0.035), (20.4, 0.05, -16.0 + s * 0.6 + 0.035), 0.0, 0)
    for x in np.arange(15.9, 20.3, 0.8):
        kit.use("timber", (0.42, 0.34, 0.28)).shade(0.15)
        kit.box((x - 0.12, -0.08, -16.95), (x + 0.12, 0.0, -15.05), 0.0, 2)
    for x in (16.4, 17.45, 19.3):
        with kit.at(x, 0.05, -16.0):
            yard.wheelset(kit)
    with kit.at(22.4, 0.0, -15.95, turn=3):
        yard.sleepers(kit, 4)
    for x, z, turn in ((24.9, -16.3, 20), (26.2, -15.8, 70)):
        with kit.at(x, 0.0, z, turn=turn):
            junk.spool(kit)
    with kit.at(28.6, 0.0, -16.0):
        yard.sand_heap(kit, 1.25)
    with kit.at(21.0, 0.0, -14.2, turn=170):
        cargo.handcart(kit)
    for x, z, turn in ((9.0, -14.2, 12), (-0.1, -14.1, 86)):
        with kit.at(x, 0.0, z, turn=turn):
            (cargo.crate if x > 5 else junk.football)(kit, *(((0.62, 0.42, 0.42),) if x > 5 else ()))


def _before_the_halls(kit):
    front = p.FRONT
    shed = p.SHED
    with kit.at(-0.05, 0.0, front + 0.75):
        yard.sand_box(kit)
    for x, z, turn in ((11.0, front + 0.95, 2), (-11.0, front + 0.9, -3)):
        with kit.at(x, 0.0, z, turn=turn):
            bench_of_planks(kit)
    for x, z in ((-16.2, front + 0.6), (-15.7, front + 0.75), (16.9, front + 0.65)):
        with kit.at(x, 0.0, z, turn=x * 30):
            cargo.drum(kit, (0.24, 0.34, 0.42) if x < 0 else (0.62, 0.3, 0.2))
    with kit.at(16.0, 0.0, front + 0.75, turn=14):
        cargo.crate(kit, (0.9, 0.6, 0.6))
    with kit.at(5.5, 0.0, front + 0.3, tilt=-9):
        gardens.ladder(kit, 3.4)
    with kit.at(-5.4, 0.0, front + 0.55, turn=4, tilt=-5):
        afloat.bicycle(kit, (1, 1, 1), "accent", basket=True)
    # Before the workshop: wheels that came out of the car, trestles, tools.
    for x, z, turn in ((-41.4, front + 2.2, 90), (-40.2, front + 2.3, 88), (-31.2, front + 1.5, 86)):
        with kit.at(x, 0.0, z, turn=turn):
            yard.wheelset(kit)
    for x, z, turn in ((-44.0, front + 1.6, 30), (-30.0, front + 1.9, 95)):
        with kit.at(x, 0.0, z, turn=turn):
            yard.trestle(kit)
    for i, x in enumerate((-44.9, -44.2, -43.3)):
        with kit.at(x, 0.0, front + 0.7, turn=i * 40):
            cargo.barrel(kit)
    with kit.at(-29.0, 0.0, front + 1.0, turn=5):
        cargo.pallets(kit, 4)
    with kit.at(6.0, 0.0, front + 1.6, turn=20):
        yard.hydrant(kit)
    with kit.at(-10.2, 0.0, front + 2.2, turn=200):
        cargo.handcart(kit)
    with kit.at(-25.0, 0.0, -25.6, turn=92):
        yard.rail_rack(kit, 4.6, 2)
    # Before the offices: bicycles, tubs, a table or two of the canteen.
    for x, turn in ((39.8, 0), (43.0, 0)):
        with kit.at(x, 0.0, front + 2.5, turn=turn * 1.0 + 15):
            ashore.table(kit, ((0.72, 0.55, 0.38), "own"), (10, 135, 250))
        with kit.at(x, 0.0, front + 2.5, turn=20):
            ashore.parasol(kit)
    for x in (30.0, 33.3):
        with kit.at(x, 0.0, front + 0.9):
            ashore.tub(kit)
    with kit.at(36.0, 0.0, front + 0.9):
        yard.bicycle_stand(kit, 4)
    for x, tone in ((35.2, ((1, 1, 1), "accent")), (36.3, ((0.2, 0.24, 0.24), "own"))):
        with kit.at(x, 0.0, front + 1.0, turn=92):
            afloat.bicycle(kit, *tone, basket=x > 36)
    with kit.at(26.0, 0.0, front + 1.4, turn=-20):
        ashore.board(kit)
    with kit.at(25.2, 0.0, p.SIDING):
        ground.buffer_stop(kit)
    # The passage beside the shed is shut with a gate of wires.
    with kit.at(0.0, 0.0, front - 0.4):
        yard.fence(kit, -shed + 0.6, p.OFFICE[0] - 0.3, 2.2)


def bench_of_planks(kit):
    """A plank on two boxes, where somebody sits in the sun at noon."""
    kit.density = 0.0
    kit.use("timber", (0.68, 0.54, 0.38))
    kit.box((-0.95, 0.42, -0.16), (0.95, 0.47, 0.16), 0.01, 0)
    for x in (-0.7, 0.7):
        kit.use("timber", (0.5, 0.4, 0.3)).shade(0.1)
        kit.box((x - 0.16, 0.0, -0.15), (x + 0.16, 0.42, 0.15), 0.014, 1)


def _ends(kit):
    """The store in the open on the left, the green strip on the right, and
    fences along both streets."""
    for z, turn, rows in ((2.6, 90, 3), (8.2, 90, 3)):
        with kit.at(-29.2, 0.0, z, turn=turn):
            yard.rail_rack(kit, 4.8, rows)
    with kit.at(-26.3, 0.0, 3.4, turn=6):
        yard.sleepers(kit, 5)
    with kit.at(-26.2, 0.0, 7.0, turn=94):
        yard.sleepers(kit, 3)
    for x, z, turn in ((-25.6, 10.6, 0), (-27.0, 11.4, 50), (-29.6, 12.4, 90)):
        with kit.at(x, 0.0, z, turn=turn):
            junk.spool(kit)
    with kit.at(-26.6, 0.0, 15.0):
        yard.sand_heap(kit, 1.5)
    # Masts that wait to be put up.
    for i in range(5):
        kit.use("iron", yard.MAST).shade(0.15)
        x, y = -24.9 + 0.24 * (i % 3) + 0.12 * (i // 3), 0.14 + 0.2 * (i // 3)
        kit.tube([(x, y, -12.2), (x, y, -7.4)], [0.11, 0.08], 7)
    for z in (-11.4, -8.4):
        kit.use("timber", (0.44, 0.36, 0.3))
        kit.box((-25.2, -0.05, z - 0.1), (-24.2, 0.05, z + 0.1), 0.0, 0)
    with kit.at(-25.0, 0.0, -2.6, turn=80):
        gardens.pot(kit, 0.3)
    for z in (-9.2, -7.6, -3.0):
        with kit.at(-26.35, 0.0, z):
            homes.bush(kit, 0.32, None if z < -8 else homes.ROSES[1], 14)
    with kit.at(-26.2, 0.0, -5.5, turn=90):
        bench_of_planks(kit)
    for s in (-1, 1):
        with kit.at(s * (p.EAST - 0.25), 0.0, 1.2, turn=90):
            yard.fence(kit, -17.6, 13.8, 1.35)
    with kit.at(30.2, 0.0, 0.0, turn=90):
        homes.hedge(kit, -10.5, 10.5, 1.0, 0.6)
    for z, turn in ((-9.5, 90), (8.5, 92)):
        with kit.at(24.3, 0.0, z, turn=turn, tilt=-4):
            afloat.bicycle(kit, *[((0.62, 0.7, 0.68), "own"), ((1, 1, 1), "accent")][z > 0], basket=z > 0)
    for x, z in ((24.2, -12.0), (-24.2, 12.6), (24.2, 12.4)):
        with kit.at(x, 0.0, z):
            cargo.bin_(kit)
    for x in (-14.0, 14.0):
        with kit.at(x, 0.0, 18.2):
            homes.bed(kit, 6.0, 0.5, 0.3)


def _yard(kit):
    ground.rails(kit)
    ground.switches(kit)
    ground.turntable(kit)
    ground.edges(kit)
    for x in MASTS:
        with kit.at(x, 0.0, BETWEEN):
            yard.mast(kit)
    yard.wires(kit, MASTS)
    for x, z, turn in POSTS:
        with kit.at(x, 0.0, z, turn=turn):
            yard.gate_lamp(kit)


def _sides(walls, kit):
    """The houses across the streets at both ends, looking at the pitch."""
    for s, seed in ((-1, 41), (1, 57)):
        with b.both(walls, kit, s * p.SIDE_FRONT, 0.0, 0.0, turn=-90 * s):
            a, c = -15.0, 24.0
            if s > 0:
                a, c = -24.0, 15.0
                town.row(walls, kit, a, c, seed, density=5.0, shops=(1, 3), first=1)
            else:
                town.row(walls, kit, -24.0 + 9.0, c, seed, density=5.0, shops=(1,), first=3)


def _town(walls, kit):
    """Streets further on, with less to their houses."""
    kit.coarse = walls.coarse = True
    with b.both(walls, kit, 0.0, 0.0, p.BACK - 9.0):
        town.row(walls, kit, -90.0, 90.0, 71, near=False, density=1.5, storeys=(4, 5), first=2)
    with b.both(walls, kit, 0.0, 0.0, p.NEAR_FRONT, turn=180):
        town.row(walls, kit, -84.0, 84.0, 83, near=False, density=2.0, shops=(5, 9, 12), first=4)
    for s in (-1, 1):
        # Along the lane beyond the halls and the next street.
        x0, x1 = sorted((s * 50.0, s * 84.0))
        with b.both(walls, kit, 0.0, 0.0, p.FRONT + 1.0):
            town.row(walls, kit, x0, x1, 91 + s, near=False, density=3.0, first=s)
        with b.both(walls, kit, 0.0, 0.0, -13.0, turn=180):
            town.row(walls, kit, -s * 84.0 if s > 0 else 53.0, -53.0 if s > 0 else 84.0, 97 + s, near=False,
                     density=1.5,
                     first=2 + s)
        with b.both(walls, kit, s * 86.0, 0.0, -22.0, turn=-90 * s):
            town.row(walls, kit, -14.0, 14.0, 103 + s, near=False, density=1.5, first=s + 3)
    with b.both(walls, kit, -52.0, 0.0, -128.0):
        b.spire(walls, kit, 38.0)


def build():
    """All kits with the set of materials each uses."""
    paving = Kit("Paving", seed=3)
    ground.ground(paving)
    things = Kit("Yard", seed=7)
    _yard(things)
    _stop(things)
    _store(things)
    _before_the_halls(things)
    _ends(things)
    hall_walls, hall = Kit("HallWalls", seed=11), Kit("Hall", seed=13)
    hall.asleep = 0.4
    halls.shed(hall_walls, hall)
    halls.workshop(hall_walls, hall)
    halls.office(hall_walls, hall)
    trams = Kit("Cars", seed=15)
    trams.asleep = 0.1
    _cars(trams)
    side_walls, side = Kit("SideWalls", seed=17), Kit("Side", seed=19)
    side.asleep = 0.5
    _sides(side_walls, side)
    town_walls, far = Kit("TownWalls", seed=21), Kit("Town", seed=23)
    far.asleep = 0.72
    _town(town_walls, far)
    return [(paving, "ground"), (things, "things"), (hall_walls, "ground"), (hall, "things"), (trams, "things"),
            (side_walls, "ground"), (side, "things"), (town_walls, "ground"), (far, "things")]


## Kits that throw no shadow in the evening, when the sun is so low that they
## would shade a pitch the match shows in the sun.
TALL = ("Side", "SideWalls", "Town", "TownWalls")


def stand_ins():
    """What throws light without being part of the depot: the pitch."""
    mesh = bpy.data.meshes.new("pitch")
    x, z = p.CAGE_X, p.CAGE_Z
    mesh.from_pydata([(-x, -z, 0.0), (x, -z, 0.0), (x, z, 0.0), (-x, z, 0.0)], [], [(0, 1, 2, 3)])
    layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
    layer.data.foreach_set("color", [0.05, 0.16, 0.34, 1.0])
    thing = bpy.data.objects.new("pitch", mesh)
    bpy.context.scene.collection.objects.link(thing)
    return [thing]


def tufts():
    """Where grass and flowers grow, for the game: x and z in centimetres, a
    turn in degrees, a size and a tone in percent."""
    rng = np.random.default_rng(93)
    found = {"Grass": [], "Tall": [], "Weed": [], "Dandelion": [], "Daisy": []}

    def put(kind, x, z, low=70, high=120):
        found[kind].append([round(x * 100), round(z * 100), int(rng.integers(0, 360)), int(rng.integers(low, high)),
                            int(rng.integers(0, 100))])

    # In the tracks: little where cars run, much on the siding.
    for x0, x1, z, many, big in ((-46.0, -24.0, p.NEAR_TRACK, 1.2, 62), (-24.0, 46.0, p.NEAR_TRACK, 0.9, 55),
                                 (-46.0, 46.0, p.FAR_TRACK, 0.9, 58), (26.0, 46.0, p.SIDING, 6.0, 95)):
        for _ in range(round((x1 - x0) * many)):
            side = rng.choice([-0.7, -0.45, -0.2, 0.2, 0.45, 0.7])
            put("Grass" if rng.random() < 0.88 else "Weed", rng.uniform(x0, x1), z + side + rng.uniform(-0.05, 0.05),
                big - 20, big + 10)
    for _ in range(90):
        put("Grass", rng.uniform(26.0, 46.0), p.SIDING + rng.uniform(-1.8, 1.8), 60, 120)
    for _ in range(26):
        put(str(rng.choice(["Dandelion", "Weed", "Tall"])), rng.uniform(25.0, 46.0), p.SIDING + rng.uniform(-1.7, 1.7),
            60, 100)
    # In the ballast and along the sleepers that hold it.
    for _ in range(210):
        put("Grass", rng.uniform(6.4, 31.0), rng.uniform(-17.0, -15.1), 45, 95)
    for _ in range(70):
        put("Grass", rng.uniform(6.4, 31.0), -14.76 + rng.uniform(-0.05, 0.08), 60, 115)
    for _ in range(22):
        put(str(rng.choice(["Dandelion", "Weed", "Tall"])), rng.uniform(6.4, 31.0), rng.uniform(-16.9, -15.1), 55, 90)
    # At the foot of the cage, of the platform and of the halls.
    for _ in range(120):
        x = rng.uniform(-23.0, 23.0)
        if min(abs(abs(x) - 4.4), abs(abs(x) - 3.2)) > 0.6:
            put("Grass", x, -13.45 - abs(rng.normal(0.0, 0.14)), 50, 105)
    for _ in range(36):
        put("Grass", rng.uniform(p.PLATFORM[0], p.PLATFORM[1]), p.PLATFORM[2] - 0.08, 45, 80)
        put("Grass", rng.uniform(p.WORKSHOP[0], 24.0), p.FRONT + 0.3, 50, 90)
    # Both ends.
    x0, x1, z0, z1 = 25.1, 30.4, -11.6, 11.6
    for _ in range(round((x1 - x0) * (z1 - z0) * 2.4)):
        put("Grass", rng.uniform(x0, x1), rng.uniform(z0, z1), 55, 105)
    for kind, many in (("Daisy", 46), ("Dandelion", 16)):
        for _ in range(many):
            put(kind, rng.uniform(x0, x1), rng.uniform(z0, z1))
    for _ in range(230):
        x = -23.6 - abs(rng.normal(0.0, 2.6))
        if x > -31.0:
            put("Grass", x, rng.uniform(-12.6, 19.0), 50, 115)
    for _ in range(80):
        put("Grass", rng.uniform(-31.0, -30.6), rng.uniform(-16.0, 15.0), 80, 135)
        put("Grass", -27.9 + rng.choice([-1.25, 1.25]) + rng.uniform(-0.1, 0.1), rng.uniform(-10.8, 0.0), 80, 135)
    for _ in range(40):
        put(str(rng.choice(["Dandelion", "Weed", "Tall"])), rng.uniform(-31.0, -24.0), rng.uniform(-12.0, 18.0),
            60, 110)
    for s in (-1, 1):
        for _ in range(260):
            put("Grass", s * rng.uniform(3.2, 31.0), rng.uniform(15.7, 18.5), 55, 100)
        for _ in range(20):
            put("Daisy", s * rng.uniform(3.2, 31.0), rng.uniform(15.7, 18.4))
    return found
