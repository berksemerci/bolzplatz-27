# SPDX-License-Identifier: GPL-2.0-or-later
"""What lies across the water, and what closes the basin at its sides: a quay
with sheds, houses behind them, cranes, a church, a mole with a light.
Imported by build.py. Seen from sixty metres and more, so large shapes and
clear colours count, and small things do not."""
import math

import numpy as np

import boats
import buildings as b
import cargo
import plan as p
import quay


def quay_wall(walls, kit):
    """The wall of the other quay, which the water shows."""
    rng = kit.rng
    z = p.FAR_EDGE
    walls.density = 3.0
    for i in range(20):
        a = -p.REACH + i * 17.0
        walls.use("granite", (0.92, 0.9, 0.86)).shade(0.08)
        walls.surface([[(a, p.WATER - 0.03, z), (a + 17.0, p.WATER - 0.03, z)],
                       [(a, 0.1, z), (a + 17.0, 0.1, z)]])
    walls.density = 0.0
    walls.use("granite", (1.0, 0.98, 0.95))
    for i in range(34):
        a = -p.REACH + i * 10.0
        walls.box((a, 0.02, z - 0.7), (a + 9.98, 0.3, z + 0.12), 0.04, 0)
    kit.density = 0.0
    kit.use("moss", (0.75, 0.75, 0.7))
    for i in range(34):
        a = -p.REACH + i * 10.0
        kit.surface([[(a, p.WATER - 0.03, z + 0.03), (a + 10.0, p.WATER - 0.03, z + 0.03)],
                     [(a, p.WATER + 0.2 + 0.1 * rng.random(), z + 0.02),
                      (a + 10.0, p.WATER + 0.2 + 0.1 * rng.random(), z + 0.02)]])
    # Timber fenders and tyres.
    for i in range(46):
        x = -115 + i * 5.0
        kit.use("timber", (0.32, 0.28, 0.24)).shade(0.15)
        kit.box((x - 0.14, p.WATER - 0.02, z), (x + 0.14, 0.12, z + 0.24), 0.0, 1)
        if i % 3 == 1:
            with kit.at(x + 2.3, -0.35, z + 0.14):
                cargo.tyre(kit, 0.36, 0.13)
        if i % 2 == 0:
            with kit.at(x + 1.2, 0.3, z - 0.35):
                kit.use("iron")
                kit.turned([(0.2, 0.0), (0.15, 0.1), (0.14, 0.4), (0.25, 0.5), (0.2, 0.62), (0, 0.65)], 7)


def fleet(kit):
    """Boats that lie at the other quay."""
    z = p.FAR_EDGE + 2.2
    for x, turn, make in ((-52.0, 180, boats.fishing_boat), (-39.0, 0, boats.launch),
                          (30.0, 0, boats.fishing_boat), (44.5, 180, boats.launch)):
        with kit.at(x, p.WATER, z, turn=turn):
            make(kit)
    for i, (x, by) in enumerate(((-24.0, "second"), (-14.5, "second"), (-5.5, "first"),
                                 (57.0, "second"))):
        with kit.at(x, p.WATER, z - 0.3, turn=180 * (i % 2)):
            boats.sailing_boat(kit, 8.2 + (i % 3) * 0.8, by, [(0.25, 0.35, 0.5), (0.52, 0.24, 0.2),
                                                             (0.3, 0.42, 0.36)][i % 3])


def sheds(walls, kit):
    """The front row, close to the water: what one sees of the shore in a
    match."""
    z = p.FAR_EDGE - 9.0

    def at(x, dz=0.0):
        return b.both(walls, kit, x, 0.0, z + dz)

    with at(-62.0):
        b.shed(walls, kit, 17.0, 5.2, 2.6, 16.0, 21, "sheet", (0.42, 0.5, 0.52), gates=2)
    with at(-45.5, 1.0):
        b.shed(walls, kit, 11.5, 4.6, 3.0, 14.0, 22, "brick", b.WHITEWASH)
    # Three gables wall to wall, the old fish hall.
    for i in range(3):
        with at(-31.0 + i * 8.6):
            b.shed(walls, kit, 8.6, 4.4, 3.3, 18.0, 30 + i, "brick", b.BRICK[0])
    with at(-1.5, 1.5):
        b.shed(walls, kit, 9.0, 3.8, 2.6, 10.0, 41, "timber", (0.66, 0.24, 0.17))
    with at(9.5, 0.5):
        b.house(walls, kit, 8.0, 2, 42, detail=False, by="wall_2", depth=9.0)
    with at(37.0, 0.0):
        b.shed(walls, kit, 15.0, 5.6, 3.2, 18.0, 44, "timber", (0.4, 0.46, 0.44), gates=2)
    with at(51.5, 1.0):
        b.shed(walls, kit, 10.0, 4.6, 3.0, 14.0, 45, "brick", b.WHITEWASH)
    with at(68.0):
        b.shed(walls, kit, 18.0, 5.8, 2.6, 18.0, 46, "sheet", (0.78, 0.76, 0.7), gates=2)
    with at(-82.0):
        b.shed(walls, kit, 16.0, 5.0, 3.0, 16.0, 47, "timber", (0.68, 0.62, 0.52), gates=2)
    with at(90.0, 1.0):
        b.shed(walls, kit, 14.0, 4.8, 3.2, 16.0, 48, "brick", b.BRICK[0])
    # Containers stand between the sheds.
    kit.density = 0.0
    for x, y, dz, by, paint in ((21.5, 0, 3.0, "first", (1, 1, 1)), (21.7, 2.6, 3.0, "own", (0.72, 0.36, 0.26)),
                                (27.8, 0, 3.4, "own", (0.8, 0.78, 0.7)), (21.4, 0, 0.0, "third", (1, 1, 1)),
                                (27.6, 0, 0.6, "own", (0.72, 0.36, 0.26)), (27.9, 2.6, 0.6, "second", (1, 1, 1)),
                                (21.6, 2.6, 0.0, "own", (0.25, 0.37, 0.48))):
        with kit.at(x, y, z + dz + 2.0):
            cargo.container(kit, by, paint, 1, detail=False)
    # Things on the quay.
    for i, x in enumerate((-70.0, -55.0, -48.0, -37.0, -20.0, -8.0, 3.0, 14.5, 33.0, 46.0, 58.0, 76.0)):
        with kit.at(x, 0.0, p.FAR_EDGE - 3.2 + 0.7 * math.sin(i * 2.1), turn=40 * math.sin(i * 1.7)):
            if i % 4 == 0:
                cargo.crate(kit, (1.6, 1.2, 1.2))
                with kit.at(1.5, 0.0, 0.2, turn=12):
                    cargo.crate(kit, (1.1, 0.9, 0.9), 0.85)
            elif i % 4 == 1:
                cargo.net_heap(kit, (2.4, 1.0, 1.4), [(0.26, 0.42, 0.38), (0.55, 0.32, 0.2)][i % 2])
            elif i % 4 == 2:
                for k in range(4):
                    with kit.at(k * 0.65, 0.0, 0.3 * (k % 2)):
                        cargo.drum(kit, [(0.2, 0.36, 0.5), (0.68, 0.3, 0.2)][k % 2])
            else:
                cargo.pallets(kit, 7)
    for x in (-68.0, -40.0, -14.0, 16.0, 42.0, 74.0):
        with kit.at(x, 0.0, p.FAR_EDGE - 2.2, turn=180, scale=1.15):
            quay.lamp(kit)


def town(walls, kit):
    """The houses behind the sheds, up to the edge of what can be seen."""
    rng = np.random.default_rng(12)
    for row, (z, low, most) in enumerate(((-116.0, 3, 4), (-138.0, 4, 5))):
        x = -118.0 + row * 5
        k = 0
        while x < 118.0:
            wide = float(rng.uniform(7.0, 12.5))
            gap = float(rng.uniform(0.0, 0.4)) if rng.random() < 0.8 else float(rng.uniform(4, 8))
            storeys = int(rng.integers(low, most + 1))
            with b.both(walls, kit, x + wide / 2, 0.0, z + float(rng.uniform(-1.2, 1.2))):
                b.house(walls, kit, wide, storeys, 100 + row * 50 + k, detail=False, depth=11.0,
                        by=["wall", "wall_2", "own", "wall"][k % 4], roofed=rng.random() < 0.75,
                        density=2.0, brick=k % 5 == 2)
            x += wide + gap
            k += 1
    with b.both(walls, kit, -34.0, 0.0, -128.0):
        b.spire(walls, kit)
    # A pair of grain silos and a tall chimney.
    kit.density = 0.0
    for x in (74.0, 81.5):
        with kit.at(x, 0.0, -124.0):
            kit.use("concrete", (0.86, 0.84, 0.8))
            profile = [(3.6, 0.0)]
            for y in (4.5, 9.0, 13.5, 18.0):
                profile += [(3.6, y), (3.7, y + 0.05), (3.7, y + 0.35), (3.6, y + 0.4)]
            kit.turned([*profile, (3.6, 19.0), (3.3, 19.6), (0.0, 20.6)], 24)
    walls.density = 0.0
    with walls.at(48.0, 0.0, -128.0):
        walls.use("brick", b.BRICK[0])
        walls.turned([(1.7, 0.0), (1.1, 25.0), (1.3, 25.2), (1.3, 26.0), (0.0, 26.0)], 14)


def cranes(kit):
    """Two old cranes against the sky."""
    for x, turn in ((-73.0, 35), (17.0, -30)):
        with kit.at(x, 0.0, p.FAR_EDGE - 4.2, turn=turn, scale=1.12):
            b.crane(kit, 3.9, simple=True)


def sides(walls, kit):
    """A wharf that closes the basin at the left, and at the right a mole with
    a light at its end, behind which the open water begins."""
    kit.density = 1.5
    # Left: a wharf from one quay to the other.
    kit.use("concrete", (0.78, 0.76, 0.72))
    x = -112.0
    kit.surface([[(x, p.WATER - 0.03, p.EDGE), (x, p.WATER - 0.03, p.FAR_EDGE)],
                 [(x, 0.05, p.EDGE), (x, 0.05, p.FAR_EDGE)]])
    kit.use("concrete", (0.7, 0.69, 0.66))
    kit.surface([[(x, 0.05, p.EDGE), (x, 0.05, p.FAR_EDGE)],
                 [(-p.REACH - 80, 0.05, p.EDGE), (-p.REACH - 80, 0.05, p.FAR_EDGE)]])
    for i, z in enumerate((-34.0, -52.0, -69.0)):
        with b.both(walls, kit, x - 7.0, 0.0, z, turn=90):
            b.shed(walls, kit, 14.0, 5.0, 3.0, 20.0, 60 + i, ["brick", "sheet", "timber"][i],
                   [b.BRICK[1], (0.5, 0.56, 0.55), (0.62, 0.26, 0.19)][i])
    # Right: the mole.
    kit.density = 1.5
    x = 118.0
    kit.use("concrete", (0.76, 0.75, 0.71))
    wide, end = 5.0, -46.0
    outline = [(x, p.FAR_EDGE), (x, end), (x + wide / 2, end + 2.0), (x + wide, end),
               (x + wide, p.FAR_EDGE)]
    kit.surface([[(q[0], p.WATER - 0.03, q[1]) for q in outline], [(q[0], 0.7, q[1]) for q in outline]])
    kit.add([(q[0], 0.7, q[1]) for q in outline], [[0, 1, 2, 3, 4]], [(q[0], -q[1]) for q in outline],
            [(q[0] - x, end + 2 - q[1]) for q in outline], [0], [(wide, 40.0)])
    kit.density = 0.0
    kit.coarse = False
    with kit.at(x + wide / 2, 0.7, end - 1.0):
        kit.use("concrete", (0.7, 0.69, 0.66))
        kit.turned([(1.9, 0.0), (1.8, 0.7), (0.0, 0.7)], 16)
        for i in range(4):
            kit.use("plain", (0.78, 0.2, 0.15) if i % 2 == 0 else (0.92, 0.91, 0.87))
            r0, r1 = 1.15 - 0.09 * i, 1.15 - 0.09 * (i + 1)
            kit.turned([(r0, 0.7 + i * 1.5), (r1, 2.2 + i * 1.5)], 16)
        kit.use("iron")
        kit.turned([(0.8, 6.7), (1.2, 6.8), (1.2, 6.92), (0.0, 6.92)], 16)
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        kit.turned([(0.55, 6.92), (0.55, 7.9)], 10)
        kit.use("plain", (0.78, 0.2, 0.15))
        kit.turned([(0.8, 7.9), (0.6, 8.25), (0.0, 8.6)], 14)
        for i in range(10):
            a = i / 10 * 2 * math.pi
            kit.use("iron")
            kit.tube([(math.sin(a) * 1.12, 6.9, math.cos(a) * 1.12),
                      (math.sin(a) * 1.12, 7.7, math.cos(a) * 1.12)], 0.025, 4)


def _plain_house(walls, kit, rng, wide, eave):
    """Walls and a roof, for a look from high above."""
    tint = b.BRICK[int(rng.integers(0, 3))]
    rise = wide * 0.34
    for out, turn in ((0.0, 0), (11.0, 180)):
        with walls.at(0.0, 0.0, -out, turn=turn):
            b.wall(walls, -wide / 2, wide / 2, 0.0, eave, gable=rise, paint=tint)
    for s, turn in ((1, 90), (-1, -90)):
        with walls.at(s * wide / 2, 0.0, -5.5, turn=turn):
            b.wall(walls, -5.5, 5.5, 0.0, eave, paint=tint)
    for x in np.linspace(-wide / 2 + 1.6, wide / 2 - 1.6, 3):
        for y in np.arange(1.0, eave - 1.9, 2.9):
            b.pane(kit, x - 0.5, y, x + 0.5, y + 1.6, 0.02)
    b.roof(kit, wide / 2, eave, eave + rise, 0.0, -11.0, over=0.2, density=1.0,
           paint=b.SLATE if rng.random() < 0.5 else b.TILE)


def behind(walls, kit):
    """The town on our side, behind the first row and past both ends."""
    rng = np.random.default_rng(33)
    walls.density, kit.density = 0.6, 0.6
    rows = [(52.0, -100.0, 100.0), (74.0, -70.0, 70.0)]
    for z, x, end in rows:
        while x < end:
            wide, eave = float(rng.uniform(9, 15)), float(rng.uniform(6.5, 10.5))
            with b.both(walls, kit, x + wide / 2, 0.0, z + float(rng.uniform(-1, 1)), turn=180):
                _plain_house(walls, kit, rng, wide, eave)
            x += wide + float(rng.uniform(0.0, 5.0))
    # Past the ends of the quay, looking towards it.
    for x, turn, z, end in ((-72.0, 90, -14.0, 44.0), (80.0, -90, 2.0, 44.0)):
        while z < end:
            wide, eave = float(rng.uniform(9, 14)), float(rng.uniform(6.0, 9.5))
            with b.both(walls, kit, x + float(rng.uniform(-1, 1)), 0.0, z + wide / 2, turn=turn):
                _plain_house(walls, kit, rng, wide, eave)
            z += wide + float(rng.uniform(0.0, 4.0))
