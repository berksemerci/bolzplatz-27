# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the park together: which thing stands where. Imported by build.py."""
import math

import bpy
import numpy as np

import afloat
import boats
import buildings as b
import cargo
import crowns
import furniture as f
import homes
import lawns
import pavilion
import planting
import walks as w
import yard
from kit import Kit

## Where lamps stand: x, z and how many globes each has. Those on the far
## bank are seen in the pond.
FAR_LAMPS = ((8.9, -35.4, 4), (-4.5, -35.0, 4), (-17.2, -34.7, 1), (19.9, -33.6, 1), (-1.4, -49.4, 1), (23.0, -44.4, 1),
             (-14.0, -51.6, 1))
LAMPS = ((-12.0, -16.85, 1), (11.6, -16.85, 1), (-23.4, -18.9, 1), (23.0, -20.8, 1), (-31.0, -34.0, 1),
         (-43.6, -33.4, 1),
         (30.6, -31.9, 1), (42.0, -31.7, 1), (25.4, -55.0, 1), (24.6, -66.0, 1), (-23.4, -41.8, 1), (-33.6, -24.6, 1),
         (33.0, 1.8, 1), (44.0, 0.6, 1), (-33.0, -2.9, 1), (-44.0, -1.6, 1), (-34.0, 22.2, 1), (34.0, 21.9, 1),
         (-54.0, 22.4, 1), (54.0, 22.8, 1))


def lamps():
    """Where light comes from at night: a place and how strong."""
    # Just under the globes, and a little towards the camera: a lamp inside
    # its own post lights nothing.
    out = [((x, w.high(x, z) + f.LAMP - 0.5, z + 0.2), 0.72 if globes == 1 else 1.0)
           for x, z, globes in (*FAR_LAMPS, *LAMPS)]
    x, z = w.BANDSTAND
    out.append(((x, 3.45, z), 0.55))
    for k in range(8):
        a = k * math.pi / 4
        out.append(((x + math.sin(a) * 4.5, 3.6, z + math.cos(a) * 4.5), 0.16))
    for s in (-1, 1):
        out.append(((w.GATE[0] + s * 2.3, 3.9, w.FAR + 0.6), 0.5))
    # Out of the window and the door of the hut, and the gallery of the boat house.
    hx, hz = w.HUT
    out.append(((hx + 1.0, 1.7, hz + 1.1), 0.16))
    bx, bz = w.BOATHOUSE
    out.append(((bx, 3.3, bz + 0.9), 0.14))
    return out


def _foot(kit, x, z, **moves):
    return kit.at(x, w.high(x, z), z, **moves)


# --- what is seen in the pond --------------------------------------------------------------------

def _shore(walls, kit):
    x, z = w.BANDSTAND
    with b.both(walls, kit, x, w.GROUND, z):
        pavilion.bandstand(walls, kit)
    with b.both(walls, kit, w.BRIDGE[0], 0.0, w.BRIDGE[1]):
        pavilion.bridge(walls, kit)
    with kit.at(w.BOATHOUSE[0], 0.0, w.BOATHOUSE[1]):
        pavilion.boathouse(kit)
    pavilion.landing(kit)
    for x, z, globes in FAR_LAMPS:
        with _foot(kit, x, z):
            f.lamp(kit, globes)
    for s in (-1, 1):
        with kit.at(w.BANDSTAND[0] + s * 2.7, w.GROUND, w.BANDSTAND[1] + 5.2):
            f.urn(kit)
    _boats(kit)
    _water_life(kit)


def _boats(kit):
    for x, z, turn, by in ((13.8, -26.9, -92, "third"), (15.7, -25.4, -84, "second"), (3.6, -24.6, 18, "third")):
        with kit.at(x, w.WATER - 0.02, z, turn=turn):
            boats.rowing_boat(kit, by, True)
    kit.density = 0.0
    import quay
    kit.rope(quay.hang((15.5, 0.25, -23.5), (w.LANDING[0] - 0.72, 0.45, -24.7), 0.1, 7), 0.013)


def _water_life(kit):
    kit.density = 0.0
    line = w.BANK
    side = lawns._inward(line)
    for x, z, wide in ((-16.6, -23.6, 2.6), (-17.6, -28.4, 2.0), (-14.9, -32.3, 1.5), (18.9, -24.0, 1.6),
                       (18.6, -28.0, 1.2),
                       (-8.0, -44.9, 2.2), (-13.9, -41.6, 1.8), (-6.7, -41.6, 1.4), (9.6, -19.2, 1.3),
                       (-11.4, -19.8, 1.5)):
        i = int(np.argmin(np.hypot(line[:, 0] - x, line[:, 1] - z)))
        at, into = line[i], side[i]
        along = math.degrees(math.atan2(-(line[(i + 1) % len(line)] - line[i - 1])[1],
                                        (line[(i + 1) % len(line)] - line[i - 1])[0]))
        with kit.at(at[0] + into[0] * 0.62, w.WATER, at[1] + into[1] * 0.62, turn=along):
            afloat.reeds(kit, wide, round(wide * 25))
            _irises(kit, wide)
    for x, z, wide, deep in ((-12.6, -24.6, 4.4, 2.6), (-14.4, -29.8, 2.2, 2.0), (7.6, -21.4, 3.2, 1.3),
                             (-10.2, -42.0, 2.4, 2.4),
                             (-1.5, -30.4, 3.6, 1.3)):
        with kit.at(x, w.WATER, z):
            afloat.lilies(kit, wide, deep, round(wide * deep * 3.2))
    for x, z, turn, drake in ((-3.2, -22.6, 20, True), (-2.4, -23.2, 35, False), (9.8, -25.6, 190, True),
                              (-9.6, -30.6, 80, False), (-10.0, -39.6, 75, True)):
        with kit.at(x, w.WATER, z):
            afloat.duck(kit, turn, drake)
    for k in range(5):
        with kit.at(-1.9 + k * 0.28, w.WATER, -23.5 - 0.14 * (k % 2)):
            afloat.duck(kit, 30, False, 0.5)
    for x, z, turn in ((-6.4, -26.6, 15), (-7.8, -27.3, 5)):
        with kit.at(x, w.WATER, z):
            afloat.swan(kit, turn)


def _irises(kit, wide):
    """Yellow flags between the reeds."""
    kit.use("plain")
    for i in range(round(wide * 3)):
        x, z = kit.between(-wide / 2, wide / 2), kit.between(-0.5, -0.1)
        for k in range(3):
            planting.leaf(kit, (x, -0.02, z), i * 1.9 + k * 2.1, kit.between(0.5, 0.75), 0.05, 0.96, 0.25,
                          (0.3, 0.42, 0.2),
                          (0.46, 0.58, 0.28), True)
        planting.disc(kit, (x, 0.62, z), 0.07, planting.YELLOW, (0.9, 0.6, 0.15))


# --- what stands on the lawns -----------------------------------------------------------------------

def _gardens(walls, kit):
    """The round garden, the beds and everything clipped."""
    x, z = w.DIAL
    with b.both(walls, kit, x, w.GROUND, z):
        f.sundial(walls, kit)
    inner, near, far, outer = w.ROUND[1], w.ROUND[2], w.ROUND[3], w.ROUND[4]
    planting.box_hedge(walls, w.circle(x, z, inner - 0.18, 0.5), 0.26, 0.26, True, w.high)
    # The outer beds end where the ways lead in.
    edges = sorted(a % 360.0 for a in w.WAYS_IN)
    for i, a in enumerate(edges):
        c = edges[(i + 1) % len(edges)] + (360.0 if i == len(edges) - 1 else 0.0)
        for r, room in ((far + 0.14, 1.24), (outer - 0.14, 1.2)):
            gap = math.degrees(room / r)
            turns = np.radians(np.linspace(a + gap, c - gap, max(4, round((c - a - 2 * gap) * r * 0.0175 / 0.5))))
            planting.box_hedge(walls, [(x + math.sin(t) * r, z + math.cos(t) * r) for t in turns], 0.3, 0.28, False,
                               w.high)
        for turn in (a + math.degrees(1.5 / 5.25), c - math.degrees(1.5 / 5.25)):
            t = math.radians(turn)
            with _foot(walls, x + math.sin(t) * 5.25, z + math.cos(t) * 5.25):
                planting.topiary(walls, "cone", 0.36)
    for bx, bz, half, deep, turn, _ in w.BEDS:
        planting.box_hedge(walls, w.oval(bx, bz, half, deep, turn, 0.42), 0.2 if bz > 0 else 0.24, 0.2, True, w.high)
    with _foot(kit, *w.ARCH, turn=20):
        f.rose_arch(kit)
    for x, z, size in ((-19.0, -17.6, 0.42), (-22.5, -17.4, 0.42), (-5.3, -17.3, 0.34), (5.1, -17.3, 0.34)):
        with _foot(walls, x, z):
            planting.topiary(walls, "ball", size)
    for x, z in ((20.0, -35.0), (22.9, -36.4)):
        with _foot(walls, x, z):
            planting.topiary(walls, "stem", 0.36)


def _keeper(walls, kit):
    x, z = w.HUT
    with b.both(walls, kit, x, w.GROUND, z, turn=24):
        pavilion.keepers_hut(walls, kit)
        kit.density = 0.0
        with kit.at(-2.05, 0.0, 0.34, turn=10):
            f.rake(kit)
        with kit.at(-1.78, 0.0, 0.3, turn=-6):
            f.spade(kit)
        with kit.at(2.5, 0.0, -0.4, scale=0.9):
            cargo.barrel(kit)
        with kit.at(2.2, 0.0, 0.62, turn=-60):
            f.watering_can(kit)
        for i, (px, high) in enumerate(((1.75, 0.3), (2.0, 0.24))):
            with kit.at(px, 0.0, 0.5 + i * 0.2):
                yard.pot(kit, high)
                with kit.at(0.0, high - 0.2, 0.0):
                    pavilion.overflowing(kit, 0.24, dense=2.4)
    with _foot(kit, -34.9, -30.6, turn=160):
        f.wheelbarrow(kit)
    with _foot(kit, -33.4, -31.4):
        f.leaf_heap(kit)


def _furniture(walls, kit):
    for x, z, globes in LAMPS:
        with _foot(kit, x, z):
            f.lamp(kit, globes)
    for x, z in w.OLD_TREES:
        with _foot(kit, x, z):
            f.round_bench(kit, 1.0)
    for x, z in ((-13.2, -16.75), (22.9, -17.4), (-24.9, -18.3), (24.95, 9.4), (-24.95, -8.6), (-6.6, -35.0)):
        with _foot(kit, x, z):
            cargo.bin_(kit)
    with _foot(kit, 26.2, -22.4, turn=24):
        f.chess_table(kit)
    for x, z, turn in ((-10.6, -16.85, 30), (24.3, -24.4, 200)):
        with _foot(kit, x, z, turn=turn):
            f.squirrel(kit)
    with _foot(kit, 20.3, -23.2, turn=90, tilt=5):
        afloat.bicycle(kit, (1, 1, 1), "accent")
    with _foot(kit, 20.25, -24.2, turn=86, tilt=5):
        afloat.bicycle(kit, (0.62, 0.7, 0.68), "own", False)
    # Ducks that have come ashore for bread.
    for x, z, turn, drake in ((0.6, -18.3, -60, True), (1.4, -17.7, 190, False), (2.4, -18.4, 150, False)):
        with _foot(kit, x, z):
            with kit.at(0.0, 0.03, 0.0):
                afloat.duck(kit, turn, drake)


def _edge_of_the_park(walls, kit):
    gx = w.GATE[0]
    f.railings(walls, kit, -w.END, gx - 2.7, w.FAR)
    f.railings(walls, kit, gx + 2.7, w.END, w.FAR)
    with b.both(walls, kit, gx, 0.0, w.FAR):
        f.park_gate(walls, kit)
    for s in (-1, 1):
        with b.both(walls, kit, s * w.END, 0.0, 0.0, turn=-90 * s):
            f.railings(walls, kit, -w.NEAR if s > 0 else w.FAR, -w.FAR if s > 0 else w.NEAR, 0.0, False)
    f.railings(walls, kit, -w.END, w.END, w.NEAR, False)


def _town(walls, kit):
    """The rows of houses across the streets around the park."""
    kit.coarse = walls.coarse = True
    kit.asleep = 0.45
    with b.both(walls, kit, 0.0, 0.0, w.FAR_FRONT):
        homes.row(walls, kit, -68.0, 68.0, 700, near=False, flat=True, density=1.3, gardens=False, first=2)
    for s, seed in ((-1, 740), (1, 760)):
        with b.both(walls, kit, s * w.END_FRONT, 0.0, 0.0, turn=-90 * s):
            homes.row(walls, kit, -30.0, 44.0, seed, near=False, flat=True, density=1.0, gardens=False, first=3)
    with b.both(walls, kit, 0.0, 0.0, w.NEAR_FRONT, turn=180):
        homes.row(walls, kit, -42.0, 42.0, 780, near=False, flat=True, density=0.8, gardens=False, first=5)
    kit.coarse = walls.coarse = False
    kit.asleep = 0.0


def build():
    """All kits with the set of materials each uses."""
    paving = Kit("Paving", seed=3)
    lawns.ground(paving)
    shore_walls, shore = Kit("ShoreWalls", seed=5), Kit("Shore", seed=7)
    lawns.banks(shore_walls)
    _shore(shore_walls, shore)
    walls, park = Kit("ParkWalls", seed=9), Kit("Park", seed=11)
    lawns.edging(park)
    _gardens(walls, park)
    _keeper(walls, park)
    _furniture(walls, park)
    _edge_of_the_park(walls, park)
    _town(walls, park)
    return [(paving, "ground"), (shore_walls, "ground"), (shore, "things"), (walls, "ground"), (park, "things")]


## Kits that throw no shadow in the evening: none, all houses are far away.
TALL = ()


def stand_ins():
    """What throws light and shadow without being part of the park: the pitch
    and the water."""
    made = []
    line = w.BANK
    for name, ring, y, colour in (
            ("pitch", [(-w.CAGE_X, w.CAGE_Z), (w.CAGE_X, w.CAGE_Z), (w.CAGE_X, -w.CAGE_Z), (-w.CAGE_X, -w.CAGE_Z)], 0.0,
             (0.3, 0.2, 0.1)),
            ("water", [tuple(q) for q in line], w.WATER, (0.03, 0.05, 0.04))):
        area = sum(a[0] * c[1] - c[0] * a[1] for a, c in zip(ring, ring[1:] + ring[:1]))
        ring = ring if area < 0 else ring[::-1]
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(x, -z, y) for x, z in ring], [], [tuple(range(len(ring)))])
        layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
        layer.data.foreach_set("color", [*colour, 1.0])
        thing = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        made.append(thing)
    return made


# --- what the game puts up ---------------------------------------------------------------------------

def growing():
    """Trees as pairs of wood and leaves, and a shrub that is only leaves."""
    out = []
    for i, (name, make) in enumerate(crowns.TREES):
        wood, leaves = Kit(name + "Wood", seed=60 + i), Kit(name + "Leaves", seed=70 + i)
        make(wood, leaves)
        out.append((wood, leaves))
    shrub = Kit("Shrub", seed=80)
    crowns.shrub(shrub)
    out.append((None, shrub))
    return out


def plants():
    """What grows in the beds."""
    out = []
    for i, (name, make) in enumerate(planting.BED_KINDS.items()):
        kit = Kit(name, seed=90 + i)
        make(kit)
        out.append(kit)
    return out


def summer():
    """What is in the park as long as its trees have leaves: the ice-cream
    man, a picnic, a kite in a tree."""
    kit = Kit("Summer", seed=40)
    with _foot(kit, 18.9, -17.5, turn=-14):
        f.ice_cart(kit)
    with _foot(kit, -21.4, -31.6, turn=-16):
        f.picnic(kit)
    for x, z, turn, pecks in ((20.6, -15.5, 190, True), (19.9, -15.9, 150, False), (18.3, -15.6, 20, True),
                              (17.7, -15.9, 60, True), (19.2, -15.3, 250, False), (-16.4, -15.6, 20, True),
                              (-17.1, -15.9, -40, False)):
        with kit.at(x, w.GROUND, z, turn=turn):
            f.pigeon(kit, pecks, (0.55, 0.57, 0.62) if turn != 150 else (0.72, 0.66, 0.6))
    x, z = w.OLD_TREES[0]
    with kit.at(x - 2.6, 5.9, z + 3.9, turn=-14, roll=24, tilt=-10):
        f.kite(kit)
    return kit


def winter():
    """What is there in a park of firs instead: a hut to get warm in, wood for
    its stove, a house for the birds, a string of bulbs along the water."""
    import quay
    kit = Kit("Winter", seed=41)
    with _foot(kit, 24.6, -38.6, turn=-16):
        pavilion.warming_hut(kit)
    with _foot(kit, 29.3, -37.4, turn=-16):
        pavilion.logs(kit)
    with _foot(kit, -19.4, -31.4, turn=10):
        pavilion.logs(kit, 1.9, 5)
    for x, z in ((17.8, -17.5), (-2.6, -18.0)):
        with _foot(kit, x, z):
            f.bird_feeder(kit)
    kit.density = 0.0
    line = [(-17.2, -34.7), (-4.5, -35.0), (8.9, -35.4), (14.5, -36.0), (19.9, -33.6)]
    posts = []
    for x, z in line:
        posts.append((x, w.high(x, z) + (2.95 if (x, z) in {(a, c) for a, c, _ in FAR_LAMPS} else 2.9), z))
    for (x, y, z), lit in zip(posts, ((a, c) in {(p, q) for p, q, _ in FAR_LAMPS} for a, c in line)):
        if not lit:
            kit.use("timber", pavilion.OAK)
            kit.tube([(x, w.high(x, z) - 0.1, z), (x, y + 0.1, z)], 0.045, 6)
    for i, (p, q) in enumerate(zip(posts, posts[1:])):
        if i == 1:
            # The bandstand has its own.
            continue
        way = quay.hang(p, q, 0.55, 17 if i == 0 else 11)
        kit.rope(way, 0.008, 3, paint=(0.3, 0.3, 0.3))
        for at in way[1:-1]:
            kit.use("plain", f.GLOW, by="lamp")
            with kit.at(*at):
                kit.turned([(0.0, -0.13), (0.045, -0.08), (0.03, -0.01), (0.0, 0.0)], 5)
    return kit


def tufts():
    """Where grass, flowers and the plants of the beds grow, for the game: x
    and z in centimetres, a turn in degrees, a size and a tone in percent; and
    how high the lawns are, in centimetres on a grid."""
    rng = np.random.default_rng(78)
    found = {"Grass": [], "Daisy": [], **{name: [] for name in planting.BED_KINDS}}
    beds = [w.oval(*bed[:5]) for bed in w.BEDS]

    def put(kind, x, z, low=70, high=120, turn=None):
        found[kind].append([round(x * 100), round(z * 100),
                            int(rng.integers(0, 360)) if turn is None else round(turn) % 360,
                            int(rng.integers(low, high)), int(rng.integers(0, 100))])

    def free(x, z, more=0.0):
        """True on the lawns only."""
        x, z = np.asarray(x, dtype=float), np.asarray(z, dtype=float)
        ok = ~w.on_path(x, z, more) & ~w.inside(w.BANK, x, z)
        ok &= np.hypot(x - w.DIAL[0], z - w.DIAL[1]) > w.ROUND[4] + more
        ok &= np.hypot(x - w.HUT[0], z - w.HUT[1] + 1.5) > 3.4
        ok &= np.maximum(np.abs(x - w.BOATHOUSE[0]) - 2.4, np.abs(z - w.BOATHOUSE[1] + 2.8) - 2.9) > 0
        for tx, tz in w.OLD_TREES:
            ok &= np.hypot(x - tx, z - tz) > 1.7
        for bed in beds:
            ok &= ~w.inside(bed, x, z)
        return ok

    def strew(kind, count, box, low=70, high=120, near=None, more=0.06):
        """`near` points in `box`, or all over it."""
        x0, x1, z0, z1 = box
        x, z = rng.uniform(x0, x1, count), rng.uniform(z0, z1, count)
        for px, pz, good in zip(x, z, free(x, z, more)):
            if good:
                put(kind, px, pz, low, high)

    # Close by the lawns are deep grass; further off only their edges are.
    strew("Grass", 1000, (-26.0, 26.0, -21.5, -16.2), 50, 95)
    strew("Grass", 380, (-46.0, 46.0, -46.0, -21.0), 60, 105)
    strew("Grass", 190, (-26.0, 26.0, 16.3, 22.4), 50, 90)
    for s in (-1, 1):
        strew("Grass", 130, (*sorted((s * 26.0, s * 40.0)), -16.0, 16.0), 60, 105)
    line, side = w.BANK, lawns._inward(w.BANK)
    stone = lawns.built_bank()
    for i in range(len(line)):
        if stone[i]:
            continue
        for _ in range(3):
            at = line[i] + rng.uniform(-0.25, 0.25, 2) - side[i] * rng.uniform(-0.05, 0.3)
            put("Grass", *at, 80, 135)
    for way, wide in w.LINES:
        for s in (-1, 1):
            edge = w.beside(way, s * (wide / 2 + 0.1))
            x, z = edge[:, 0], edge[:, 1]
            good = free(x, z, 0.02) & (np.abs(x) < 40) & (z > -52) & (z < 24)
            for at in edge[good]:
                if rng.random() < 0.55:
                    put("Grass", *(at + rng.uniform(-0.2, 0.2, 2) * (1.0, 0.25)), 65, 115)
    strew("Daisy", 190, (-27.0, 27.0, -22.0, -16.2), 70, 115, more=0.2)
    strew("Daisy", 90, (-44.0, 44.0, -44.0, -22.0), 80, 125, more=0.2)
    strew("Daisy", 60, (-26.0, 26.0, 16.4, 21.5), 70, 110, more=0.2)


    # The beds, each kind as close as it grows.
    room = {"tulips": ("Tulips", 0.86, 0.6), "roses": ("Roses", 0.74, 0.7), "lavender": ("Lavender", 0.52, 0.5),
            "border": ("Border", 0.98, 0.9)}
    for x, z, half, deep, turn, what in w.BEDS:
        kind, along, across = room[what]
        rows = max(1, round((2 * deep - 0.3) / across))
        count = max(1, round((2 * half - 0.5) / along))
        s, c = math.sin(math.radians(turn)), math.cos(math.radians(turn))
        for j in range(rows):
            v = (j - (rows - 1) / 2) * across
            for i in range(count):
                u = (i - (count - 1) / 2) * along + (along * 0.25 if j % 2 else 0.0)
                spin = None if kind in ("Roses", "Lavender") else turn + rng.uniform(-6, 6)
                put(kind, x + u * c + v * s, z - u * s + v * c, 88, 108, spin)
    x, z = w.DIAL
    for i in range(10):
        a = i * math.pi / 5
        put("Tulips", x + math.sin(a) * 1.72, z + math.cos(a) * 1.72, 95, 108, math.degrees(a))
    for i in range(38):
        a = i * math.pi * 2 / 38
        at = (x + math.sin(a) * 5.25, z + math.cos(a) * 5.25)
        if min(abs((math.degrees(a) - t + 180) % 360 - 180) for t in w.WAYS_IN) > 21:
            put("Roses" if i // 3 % 2 else "Lavender", *at, 90, 110)

    step = 1.5
    x0, z0 = -66.0, -72.0
    xs, zs = np.arange(x0, 66.1, step), np.arange(z0, 45.1, step)
    gx, gz = np.meshgrid(xs, zs)
    tall = np.round(w.height(gx, gz) * 100).astype(int)
    return {"ground": [x0, z0, step, len(xs)], "high": tall.ravel().tolist(), **found}
