# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the blocks of flats and their streets together: which thing stands
where. Imported by build.py."""
import math

import bpy
import numpy as np

import afloat
import ashore
import buildings as b
import flat_homes as flats
import flat_life as life
import flat_plan as p
import flat_shops as shops
import flat_street as street
import homes
import junk
from kit import Kit

CREAM, IRON = flats.CREAM, flats.IRON
## Street lamps: x, z and where their arm points to, in degrees.
LAMPS = [(-13.2, p.CURB - 0.45, 0), (1.9 + 1.2, p.CURB - 0.45, 0), (13.2, p.CURB - 0.45, 0), (26.2, p.CURB - 0.45, 0),
         (-41.6, p.CURB - 0.45, 0), (43.6, p.CURB - 0.45, 0), (57.0, p.CURB - 0.45, 0), (-57.0, p.CURB - 0.45, 0),
         (-27.6, p.FAR_FRONT - 2.4, 90), (-16.8, -39.6, -90), (-28.0, -50.0, 90),
         (-19.1, p.FAR + 0.45, 180), (7.6, p.FAR + 0.45, 180), (24.0, p.FAR + 0.45, 180)]
LAMPS += [(s * (p.EAST + p.STREET + 0.45), z, -90 * s) for s in (-1, 1) for z in (-13.0, 1.5, 15.5)]
# Those of the near street stand by the houses, where no camera gets them before its eye.
LAMPS += [(s * x, p.NEAR_FRONT - 0.6, 180) for s in (-1, 1) for x in (9.0, 28.0, 50.0)]


def lamps():
    """Where light comes from at night: a place and how strong."""
    out = []
    for x, z, turn in LAMPS:
        a = math.radians(turn)
        out.append(((x + math.sin(a) * 1.15, 4.6, z + math.cos(a) * 1.15), 0.72))
    # What comes out of the shops, from under their cloths, and of the kiosk.
    for x, power in SHOPS:
        out.append(((x, 2.2, p.FAR_FRONT + 1.0), power))
        # And inside, over what is for sale.
        out.append(((x - 0.3, 2.3, p.FAR_FRONT - 0.45), 0.03))
    x, z = p.KIOSK
    out.append(((x, 2.1, z + 2.1), 0.3))
    out.append(((-14.0, 2.1, p.CURB - 2.0), 0.16))
    return out


def _row():
    """The far row, house by house: what it is like and the x of its middle."""
    brick = ("brick", "own", b.BRICK[2])
    red = ("brick", "own", b.BRICK[1])
    plain = lambda by, k=1.0: ("plaster", by, (k, k, k))
    houses = [
        # The corner of the square: a café under a round oriel with a point.
        dict(wide=9.4, floors=5, columns=["-wew", "-wew", "-wew", "-wfw"],
             ground=[("cup", 2.1), ("door", 0.75), ("bread", 1.15)], look=plain("wall"), trim="stucco", roof="mansard",
             tint=b.SLATE, dormers=3, turret=-1, awning="stripe",
             tones=[((1, 1, 1), "accent"), ((0.5, 0.24, 0.2), "own"), ((0.5, 0.24, 0.2), "own")],
             sides={-1: ("wfdw", [("window", 1), ("window", 1), ("book", 2)])}),
        # Brick between the wars: small panes, white frames, a tiled roof.
        dict(wide=8.2, floors=4, columns=["dsd", "dsd", "dsd"],
             ground=[("fruit", 1.15), ("door", 0.7), ("scissors", 1.15)], look=brick, trim="brick",
             roof="saddle", tint=b.TILE, dormers=3, awning="plain",
             tones=[((0.24, 0.38, 0.33), "own"), ((0.86, 0.82, 0.72), "own"), ((0.26, 0.34, 0.45), "own")]),
        # The fifties: plain walls, balconies with panels in the paint of the ground.
        dict(wide=10.6, floors=5, columns=["bdb", "bdb", "bdb", "bdb"],
             ground=[("window", 0.62), ("door", 0.52), ("pass", 1.12), ("bike", 0.74)], look=plain("wall_2"),
             trim="band", roof="deck", garden=True, rails=("panel", (1, 1, 1), "accent"), awning="plain", hut=2.5,
             tones=[((0.3, 0.42, 0.46), "own")]),
        # Stucco once more, with bays on both sides and round dormers.
        dict(wide=8.0, floors=4, columns=["ewe", "ewe", "fwf"], ground=[("wash", 1.3), ("door", 0.65), ("dress", 1.05)],
             look=plain("first"), trim="stucco", roof="mansard", tint=(0.9, 0.5, 0.4), dormers=3, round=True,
             awning="round", rails=("belly", IRON, "own"),
             tones=[((0.92, 0.9, 0.84), "own"), ((0.5, 0.24, 0.2), "own"), ((0.3, 0.4, 0.46), "own")]),
        # The other corner.
        dict(wide=8.3, floors=5, columns=["wbw", "wbw", "wbw", "wfw"],
             ground=[("flower", 1.35), ("door", 0.65), ("tv", 1.0)], look=plain("second"),
             low=red, trim="band", roof="mansard", tint=b.TILE, dormers=3, rails=("belly", IRON, "own"),
             awning="stripe", frame=(0.4, 0.5, 0.45),
             tones=[((0.3, 0.45, 0.38), "own"), ((0.5, 0.24, 0.2), "own"), ((0.6, 0.46, 0.33), "own")],
             sides={1: ("wdwd", [("window", 1), ("door", 0.8), ("window", 1), ("window", 1.2)])})]
    whole = sum(one["wide"] for one in houses)
    grow = (p.INNER - p.SQUARE[1]) / whole
    x = p.SQUARE[1]
    for one in houses:
        one["wide"] *= grow
        one["x"] = x + one["wide"] / 2
        x += one["wide"]
    return houses


FAR_ROW = _row()


def _places():
    """Where the shops of the far row are: kind, x of their middle."""
    out = []
    for one in FAR_ROW:
        bay = one["wide"] / len(one["columns"][0])
        x = one["x"] - one["wide"] / 2
        for what, span in one["ground"]:
            out.append((what, x + span * bay / 2))
            x += span * bay
    return out


AT = dict(_places())
SHOPS = [(x, 0.22) for what, x in _places() if what in shops.KINDS]


def _front(walls, kit):
    """The row across the far street: what one sees of the town in a match."""
    # Ivy on the brick house, roses between the doors of its neighbours.
    with kit.at(0.0, 0.0, p.FAR_FRONT):
        kit.density = 0.0
        x = FAR_ROW[1]["x"] + FAR_ROW[1]["wide"] / 2 - 0.35
        life.ivy(kit, [(x, 0.1), (x + 0.05, 2.0), (x - 0.1, 3.9), (x - 0.35, 5.6), (x - 0.7, 7.4)], 0.55, 62)
        life.ivy(kit, [(x, 3.7), (x - 1.2, 4.15), (x - 2.6, 4.1)], 0.3, 50)
        x = FAR_ROW[3]["x"] + FAR_ROW[3]["wide"] / 2 - 0.2
        homes.climber(kit, [(x, 0.1), (x - 0.05, 2.2), (x + 0.1, 3.9), (x - 0.1, 5.9)], homes.ROSES[0], 9, 0.34)
    for i, one in enumerate(FAR_ROW):
        with b.both(walls, kit, one["x"], 0.0, p.FAR_FRONT):
            flats.house(walls, kit, one, 40 + i, 2, density=10.0)


def _pavement(kit):
    """What the shops put out on the pavement, and who else left things there."""
    rng = np.random.default_rng(77)
    kit.density = 0.0
    z = p.FAR_FRONT
    # The café: tables in the sun, a parasol, a board, small trees in tubs.
    cup = AT["cup"]
    for x, dz, chairs, shade in ((cup - 1.7, 1.5, (20, 140, 265), True), (cup + 0.6, 1.35, (90, 260), False),
                                 (cup - 4.3, 0.2, (0, 120, 240), True), (cup - 4.6, -2.6, (60, 200), False)):
        with kit.at(x, p.KERB, z + dz, turn=x * 40):
            ashore.table(kit, ((0.74, 0.57, 0.4), "own"), chairs)
        if shade:
            with kit.at(x, p.KERB, z + dz, turn=20):
                life.shade(kit, radius=1.35, high=2.55)
    with kit.at(cup + 2.3, p.KERB, z + 1.9, turn=14):
        ashore.board(kit)
    for x in (cup - 2.5, cup + 1.9):
        with kit.at(x, p.KERB, z + 0.45):
            ashore.tub(kit)
    # The greengrocer: crates on trestles under the cloth.
    fruit = AT["fruit"]
    for i in range(5):
        for j in range(2):
            with kit.at(fruit - 1.3 + i * 0.63, 0.36 + 0.3 * (1 - j), z + 0.45 + j * 0.42):
                shops.fruit_crate(kit, rng, shops.FRUIT[(i + j * 3) % len(shops.FRUIT)], 24)
    kit.use("timber", (0.6, 0.46, 0.33))
    for i in range(4):
        x = fruit - 1.55 + i * 1.05
        kit.box((x - 0.03, 0.0, z + 0.3), (x + 0.03, 0.62, z + 0.36), 0.0, 1)
        kit.box((x - 0.03, 0.0, z + 0.98), (x + 0.03, 0.36, z + 1.04), 0.0, 1)
    for x, dz in ((fruit + 1.75, 0.7), (fruit + 2.0, 1.15)):
        with kit.at(x, p.KERB, z + dz, turn=x * 30):
            shops.fruit_crate(kit, rng, None, 0)
    # The bicycle repair: two wait for their turn, one stands on its head.
    bike = AT["bike"]
    for x, dz, turn, paint in ((bike + 0.3, 1.6, 8, ((1, 1, 1), "accent")),
                               (bike - 1.5, 1.9, -6, ((0.62, 0.7, 0.68), "own"))):
        with kit.at(x, p.KERB, z + dz, turn=turn, tilt=-6):
            afloat.bicycle(kit, *paint, basket=False)
    with kit.at(bike + 1.5, p.KERB, z + 0.35, turn=90):
        junk.tyre(kit)
    # The flower shop.
    flower = AT["flower"]
    for i in range(9):
        shops.bucket(kit, flower - 1.5 + (i % 5) * 0.6, p.KERB + (0.24 if i > 4 else 0.0) + 0.0,
                     z + (0.95 if i < 5 else 0.45), rng, 1.15)
    kit.use("timber", (0.6, 0.46, 0.33))
    kit.box((flower - 1.7, 0.0, z + 0.28), (flower + 0.75, 0.25, z + 0.64), 0.0, 0)
    for x in (flower + 1.3, flower + 1.9):
        with kit.at(x, p.KERB, z + 0.55):
            ashore.tub(kit)
    # A rack with clothes, the boxes of the grocer next door, a second board.
    dress = AT["dress"]
    with kit.at(dress - 0.1, p.KERB, z + 1.2, turn=6):
        kit.use("steel", street.STEEL)
        for x in (-0.7, 0.7):
            kit.tube([(x, 0.0, -0.25), (x, 0.03, 0.25)], 0.014, 4)
            kit.tube([(x, 0.0, 0.0), (x, 1.5, 0.0)], 0.014, 4)
        kit.tube([(-0.72, 1.5, 0.0), (0.72, 1.5, 0.0)], 0.014, 4)
        for i in range(8):
            kit.use("canvas", (1, 1, 1) if i % 3 else (0.9, 0.86, 0.78), ["first", "accent", "own", "third"][i % 4]
                    if i % 3 else "own", size=0.6)
            x = -0.58 + i * 0.165
            kit.box((x - 0.035, 1.46 - float(rng.uniform(0.7, 1.0)), -0.2), (x + 0.035, 1.46, 0.2), 0.0, 1)
    with kit.at(AT["wash"] - 2.0, p.KERB, z + 1.9, turn=-12):
        ashore.board(kit)
    # The stop of the bus, the telephone box, the post box and the hydrant.
    with kit.at(-9.3, p.KERB, p.CURB - 1.1, turn=0):
        street.shelter(kit)
    with kit.at(-6.3, p.KERB, p.CURB - 0.45, turn=90):
        street.sign_post(kit, "bus", round_=True)
    with kit.at(15.2, p.KERB, p.CURB - 0.9):
        street.phone_box(kit)
    with kit.at(16.4, p.KERB, p.CURB - 0.75, turn=180):
        street.post_box(kit)
    with kit.at(4.6, p.KERB, p.CURB - 0.5):
        street.hydrant(kit)
    for x in (-4.9, 9.1, 21.4):
        with kit.at(x, p.KERB, p.CURB - 0.5, turn=180):
            street.bin_(kit)
    with kit.at(23.2, p.KERB, p.CURB - 1.0):
        street.bike_stand(kit, 4)
    for x, turn, paint in ((22.5, 91, ((0.24, 0.34, 0.42), "own")), (23.95, 268, ((0.72, 0.3, 0.26), "own"))):
        with kit.at(x, p.KERB, p.CURB - 1.0, turn=turn, tilt=3):
            afloat.bicycle(kit, *paint)
    with kit.at(8.2, p.KERB, p.CURB - 1.3, turn=184, tilt=0):
        afloat.bicycle(kit, (0.42, 0.5, 0.42), "own")
    for s in (-1, 1):
        for z_, turn in ((p.FAR + 0.45, 0), (p.CURB - 0.45, 180)):
            with kit.at(s * 2.7, 0.0, z_, turn=turn):
                _crossing_sign(kit)
    with kit.at(26.4, 0.0, p.CURB + 0.62, turn=8):
        street.moped(kit, (0.62, 0.74, 0.7))
    # Who watches all of this from a sill.
    with kit.at(FAR_ROW[1]["x"] + 2.75, flats.G + 0.92, z + 0.1, turn=80, scale=0.95):
        junk.cat(kit, (0.34, 0.31, 0.3))
    # Dustbins in the passage.
    for i in range(3):
        with kit.at(AT["pass"] + 0.95, p.KERB, z - 3.0 - i * 0.75, turn=-90):
            _dustbin(kit, i)


def _crossing_sign(kit):
    """A striped post at a zebra crossing with a round lamp on it."""
    for i in range(6):
        kit.use("plain", (0.92, 0.9, 0.85) if i % 2 else (0.22, 0.23, 0.24))
        kit.turned([(0.045, i * 0.42), (0.045, (i + 1) * 0.42)], 7)
    with kit.at(0.0, 2.52, 0.0):
        kit.use("plain", (1.0, 0.72, 0.34), by="lamp")
        kit.turned([(0.06, 0.0), (0.15, 0.08), (0.17, 0.18), (0.12, 0.29), (0.0, 0.34)], 9)


def _dustbin(kit, k):
    kit.use("plain", [(0.3, 0.36, 0.33), (0.36, 0.4, 0.44), (0.3, 0.36, 0.33)][k % 3])
    kit.prism([(-0.27, 0.06), (0.27, 0.06), (0.31, 1.0), (-0.31, 1.0)], -0.28, 0.3, 0.0)
    kit.use("plain", [(0.24, 0.3, 0.27), (0.85, 0.7, 0.34), (0.36, 0.5, 0.62)][k % 3])
    kit.box((-0.33, 1.0, -0.34), (0.33, 1.07, 0.34), 0.0, 0)


def _square(kit):
    """The open place at the left: a fountain, chairs round it, a stall for
    books; its middle is left to a tree or a landmark."""
    kit.density = 0.0
    with kit.at(p.FOUNTAIN[0], p.KERB, p.FOUNTAIN[1]):
        street.fountain(kit)
    for turn in (130, 235):
        a = math.radians(turn)
        with kit.at(p.FOUNTAIN[0] + math.sin(a) * 3.3, p.KERB, p.FOUNTAIN[1] + math.cos(a) * 3.3, turn=turn):
            b.bench(kit)
    for x, z in ((-28.3, -33.4), (-28.3, -39.6)):
        with kit.at(x, p.KERB, z):
            ashore.tub(kit)
    # Somebody feeds the birds here.
    rng = np.random.default_rng(3)
    for _ in range(9):
        x, z = p.FOUNTAIN[0] + float(rng.uniform(-1.5, 3.4)), p.FOUNTAIN[1] + 2.4 + float(rng.uniform(-0.2, 1.3))
        with kit.at(x, p.KERB, z, turn=float(rng.uniform(0, 360)), scale=float(rng.uniform(0.9, 1.1))):
            pigeon(kit)


def pigeon(kit, tone=(0.55, 0.58, 0.63)):
    kit.use("plain", tone).shade(0.15)
    kit.surface([[(x, y + math.cos(a) * r, math.sin(a) * r * 0.8) for a in np.linspace(0, 2 * math.pi, 7)][::-1]
                 for x, y, r in ((-0.2, 0.13, 0.008), (-0.1, 0.13, 0.05), (0.02, 0.12, 0.07), (0.1, 0.16, 0.05),
                                 (0.13, 0.23, 0.03), (0.16, 0.25, 0.028), (0.2, 0.24, 0.004))])


def _strip(kit):
    """What stands between the fence and the far street."""
    kit.density = 0.0
    far, near = p.STRIP
    m = (p.SAND[0] + p.SAND[1]) / 2
    with kit.at(m, 0.0, (far + near) / 2 + 0.25):
        street.playground(kit)
    # A low fence of hoops around it.
    kit.use("steel", (0.4, 0.5, 0.47))
    for x0, x1, z in ((p.SAND[0], p.SAND[1], far + 0.1), (p.SAND[0], m - 1.0, near - 0.1),
                      (m + 1.0, p.SAND[1], near - 0.1)):
        count = round((x1 - x0) / 0.85)
        for i in range(count):
            a, c = x0 + (x1 - x0) * i / count + 0.06, x0 + (x1 - x0) * (i + 1) / count - 0.06
            kit.tube([(a, 0.0, z), (a, 0.42, z), (a + 0.1, 0.52, z), (c - 0.1, 0.52, z), (c, 0.42, z), (c, 0.0, z)],
                     0.016, 4)
    for (a, c), gap in zip(p.LAWNS, ((-11.4, -9.8), None)):
        street.hedge_around(kit, a + 0.25, c - 0.25, far + 0.42, near, gap)
    street.hedge_around(kit, p.CORNER[0] + 0.3, p.CORNER[1] - 0.3, far + 0.42, near)
    with kit.at(6.3, 0.0, -17.9, turn=3):
        street.table_tennis(kit)
    with kit.at(4.55, 0.0, -18.9, turn=40):
        junk.satchel(kit)
    with kit.at(9.0, 0.03, -16.8, turn=70):
        junk.jacket(kit, (0.42, 0.52, 0.6))
    # Beds with flowers along the way to the crossing and by the lawns' ends.
    for x, z, wide, turn in ((-3.3, -17.6, 3.6, 90), (3.3, -17.6, 3.6, 90), (-17.7, -17.4, 2.6, 90)):
        with kit.at(x, 0.03, z, turn=turn):
            homes.bed(kit, wide, 0.5, 0.3, 0.6)
    for x, z, size, tone in ((-16.6, -19.2, 0.62, 0), (-12.4, -19.1, 0.5, None), (11.6, -19.0, 0.6, 1),
                             (25.0, -18.9, 0.66, 2), (29.4, -18.8, 0.6, None)):
        with kit.at(x, 0.0, z):
            homes.bush(kit, size, homes.ROSES[tone] if tone is not None else None, 24)
    # The corner with the kiosk.
    x, z = p.KIOSK
    with kit.at(x, 0.0, z):
        street.kiosk(kit)
    for x, z, chairs in ((15.0, -17.0, (40, 220)), (21.7, -17.2, (100, 300))):
        with kit.at(x, 0.0, z):
            ashore.table(kit, ((1, 1, 1), "accent"), chairs)
    with kit.at(21.5, 0.0, -19.6, turn=90):
        street.bike_stand(kit, 3)
    with kit.at(21.5, 0.0, -18.9, turn=2, tilt=3):
        afloat.bicycle(kit, (1, 1, 1), "accent")
    for x, z in ((-19.0, -15.9), (13.2, -15.9), (23.7, -15.9), (-24.6, 14.5), (24.6, 14.5)):
        with kit.at(x, 0.0, z):
            street.bin_(kit)
    with kit.at(-13.6, 0.03, -18.2, turn=-40):
        junk.football(kit)
    # Hedges at the ends, low ones behind the near side.
    x0, x1, z0, z1 = p.END_LAWN
    a0, a1, n0, n1 = p.NEAR_LAWN
    for s in (-1, 1):
        with kit.at(s * (x1 - 0.4), 0.0, (z0 + z1) / 2, turn=90):
            long = (z1 - z0) / 2 - 0.3
            homes.hedge(kit, -long, -1.0, 0.85, 0.55, 0.5)
            homes.hedge(kit, 1.0, long, 0.85, 0.55, 0.5)
        a, c = sorted((s * (a0 + 0.3), s * (a1 - 0.3)))
        with kit.at(0.0, 0.0, n1 - 0.4):
            homes.hedge(kit, a, c, 0.7, 0.5, 0.7)
        with kit.at(s * 27.6, 0.0, 9.4):
            homes.bush(kit, 0.6, homes.ROSES[0 if s > 0 else 3], 22)
    for x, z, turn in LAMPS:
        with kit.at(x, 0.0, z, turn=turn):
            street.lamp(kit)


def _sides(walls, kit):
    """The rows at both ends, looking at the pitch."""
    for s, seed, first in ((-1, 62, 4), (1, 55, 1)):
        long = (p.FAR + 3.0, p.NEAR - 3.0)
        with b.both(walls, kit, s * p.SIDE_FRONT, 0.0, 0.0, turn=-90 * s):
            a, c = long if s > 0 else (-long[1], -long[0])
            flats.row(walls, kit, a, c, seed, 1, density=6.0, first=first, ends=(-1, 1))
    # The street past the square goes on between more of them.
    with b.both(walls, kit, -p.SIDE_FRONT, 0.0, 0.0, turn=90):
        flats.row(walls, kit, -p.FAR_FRONT + p.DEEP, 76.0, 66, 1, density=4.0, first=2)
    with b.both(walls, kit, 0.0, 0.0, p.SQUARE_BACK):
        flats.row(walls, kit, p.SQUARE[0], p.SQUARE[1], 69, 1, density=5.0, first=0, floors=(4, 4))


def _town(walls, kit):
    """The streets further on: the same houses with less to them."""
    kit.coarse = walls.coarse = True
    for s, seed in ((-1, 160), (1, 170)):
        x0, x1 = sorted((s * p.BEYOND, s * p.OUTER))
        with b.both(walls, kit, 0.0, 0.0, p.FAR_FRONT):
            flats.row(walls, kit, x0, x1, seed, 1 if s < 0 else 0, density=3.0, first=1, ends=(1,) if s < 0 else (-1,))
        with b.both(walls, kit, 0.0, 0.0, p.NEAR_FRONT, turn=180):
            flats.row(walls, kit, x0, x1, seed + 5, 0, density=1.5, first=4)
        # Back to back with the rows at the ends.
        with b.both(walls, kit, s * (p.SIDE_FRONT + 2 * p.DEEP + 12.0), 0.0, 0.0, turn=90 * s):
            flats.row(walls, kit, -18.0, 18.0, seed + 40, 0, density=1.0, hidden=True)
    # The yard behind the far row, its other side, and the house that closes it.
    with b.both(walls, kit, 0.0, 0.0, p.YARD_BACK - p.DEEP, turn=180):
        flats.row(walls, kit, -p.INNER, -p.SQUARE[1], 190, 0, density=1.0, hidden=True)
    with b.both(walls, kit, p.SQUARE[1], 0.0, 0.0, turn=-90):
        flats.row(walls, kit, p.FAR_FRONT - p.DEEP - 13.4, p.FAR_FRONT - p.DEEP, 181, 0, density=2.0, first=6,
                  floors=(4, 4))
    with b.both(walls, kit, p.BEYOND, 0.0, 0.0, turn=-90):
        flats.row(walls, kit, -84.0, p.FAR_FRONT - p.DEEP, 183, 0, density=1.0, first=3)
    with b.both(walls, kit, p.INNER, 0.0, 0.0, turn=90):
        flats.row(walls, kit, 57.0 + p.DEEP, 92.0, 184, 0, density=1.0, first=1, hidden=True)
    with b.both(walls, kit, 0.0, 0.0, p.NEAR_FRONT, turn=180):
        flats.row(walls, kit, -p.INNER, p.INNER, 186, 0, density=2.5, first=2)
    for x0, x1, z, seed in ((-p.INNER, p.INNER, -83.0, 201), (-p.OUTER, -p.BEYOND, -83.0, 202),
                            (p.BEYOND, p.OUTER, -83.0, 203), (-p.OUTER, -p.BEYOND, 70.0, 204),
                            (-p.INNER, p.INNER, 70.0, 205), (p.BEYOND, p.OUTER, 70.0, 206)):
        with b.both(walls, kit, 0.0, 0.0, z):
            flats.row(walls, kit, x0, x1, seed, 0, density=0.8, hidden=True)
    with b.both(walls, kit, -34.6, 0.0, -124.0):
        b.spire(walls, kit, 36.0)


def build():
    """All kits with the set of materials each uses."""
    paving = Kit("Paving", seed=3)
    street.ground(paving)
    things = Kit("Street", seed=7)
    street.edging(things)
    _strip(things)
    _pavement(things)
    _square(things)
    front_walls, front = Kit("FrontWalls", seed=11), Kit("Front", seed=13)
    front.asleep = 0.3
    _front(front_walls, front)
    side_walls, side = Kit("SideWalls", seed=15), Kit("Side", seed=17)
    side.asleep = 0.45
    _sides(side_walls, side)
    town_walls, town = Kit("TownWalls", seed=19), Kit("Town", seed=21)
    town.asleep = 0.55
    _town(town_walls, town)
    return [(paving, "ground"), (things, "things"), (front_walls, "ground"), (front, "things"),
            (side_walls, "ground"), (side, "things"), (town_walls, "ground"), (town, "things")]


## Kits that throw no shadow in the evening, when the sun is so low that they
## would shade a pitch the match shows in the sun.
TALL = ("Side", "SideWalls", "Town", "TownWalls")


def apart():
    """What only some of these grounds have, and the grates the trees of the
    streets stand in."""
    out = []
    for name, make in (("Grate", street.grate), ("Lights", street.strings_of_light), ("Market", street.market_stand),
                       ("FlowerCart", street.flower_cart), ("StationClock", street.station_clock),
                       ("Pillar", street.pillar), ("TaxiLight", street.taxi_light)):
        kit = Kit(name, seed=31)
        make(kit)
        out.append(kit)
    return out


def stand_ins():
    """What throws light without being part of the streets: the pitch."""
    mesh = bpy.data.meshes.new("pitch")
    x, z = p.CAGE_X, p.CAGE_Z
    mesh.from_pydata([(-x, -z, 0.0), (x, -z, 0.0), (x, z, 0.0), (-x, z, 0.0)], [], [(0, 1, 2, 3)])
    layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
    layer.data.foreach_set("color", [0.14, 0.22, 0.08, 1.0])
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

    far, near = p.STRIP
    lawns = [(a, c, far + 0.7, near) for a, c in (*p.LAWNS, p.CORNER)]
    x0, x1, z0, z1 = p.END_LAWN
    a0, a1, n0, n1 = p.NEAR_LAWN
    for s in (-1, 1):
        lawns.append((*sorted((s * x0, s * (x1 - 0.7))), z0, z1))
        lawns.append((*sorted((s * a0, s * a1)), n0, n1 - 0.7))
    for x0, x1, z0, z1 in lawns:
        area = (x1 - x0) * (z1 - z0)
        # Mown, and trodden thin: little of it stands up but at the edges.
        for _ in range(round(area * 2.1)):
            put("Grass", rng.uniform(x0 + 0.1, x1 - 0.1), rng.uniform(z0 + 0.1, z1 - 0.1), 50, 90)
        for _ in range(round((x1 - x0) * 2.4)):
            put("Grass", rng.uniform(x0 + 0.1, x1 - 0.1), (z0 if rng.random() < 0.4 else z1) + rng.uniform(-0.14, 0.04),
                75, 125)
        for _ in range(round((z1 - z0) * 2.4)):
            put("Grass", (x0 if rng.random() < 0.5 else x1) + rng.uniform(-0.08, 0.08), rng.uniform(z0 + 0.1, z1 - 0.1),
                75, 125)
        for kind, share in (("Daisy", 0.45), ("Dandelion", 0.14)):
            for _ in range(round(area * share)):
                put(kind, rng.uniform(x0 + 0.2, x1 - 0.2), rng.uniform(z0 + 0.2, z1 - 0.2))
    found["Grass"] = [t for t in found["Grass"] if not (4.8 < t[0] / 100 < 7.8 and -18.8 < t[1] / 100 < -17.0)]
    # Weeds in the gaps of the kerbs and at the foot of the fences.
    for _ in range(26):
        put("Weed", rng.uniform(-30.0, 30.0), far - 0.1 + rng.uniform(-0.06, 0.06), 45, 90)
    for _ in range(18):
        x = rng.uniform(-30.0, 30.0)
        put("Tall", x, far + 0.16, 35, 60)
    return found
