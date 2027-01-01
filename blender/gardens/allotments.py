# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the allotments together: which thing stands where. Imported by
build.py."""
import math

import bpy
import numpy as np

import afloat
import ashore
import backs
import buildings as b
import cargo
import crops
import diggings
import furniture as f
import homes
import huts
import junk
import oddments as o
import planting
import plots as p
import yard
from huts import SAND, WHITE
from kit import Kit
from pavilion import overflowing

G = p.GROUND
OCHRE, SAGE, TEAL = (0.84, 0.66, 0.36), (0.6, 0.7, 0.54), (0.42, 0.6, 0.6)
## Where the greenhouses stand.
GLASS = (12.25, 17.75)


def lamps():
    """Where light comes from at night: a place and how strong."""
    out = [((x, 3.42, z), 0.95) for x, z in p.LANTERNS]
    for (x, z), door in zip(p.SHEDS, (0.42, 0.42, 0.62, 0.42, 1.6, 0.42, 0.42, 0.42)):
        out.append(((x + door, 1.66, z + 0.5), 0.22))
    # The string of bulbs over the coffee table.
    out += [((x, 2.35, z), 0.13) for x, z in ((5.6, -25.4), (7.4, -23.6), (8.8, -21.4))]
    # A bulb in each greenhouse.
    out += [((x, 1.9, -26.1), 0.42) for x in GLASS]
    return out


def _ground(kit, x, z, **moves):
    return kit.at(x, G, z, **moves)


# --- what parts the plots ---------------------------------------------------------------------------

def _line(x0, z0, x1, z1, step=1.25):
    count = max(2, round(math.hypot(x1 - x0, z1 - z0) / step) + 1)
    return list(zip(np.linspace(x0, x1, count), np.linspace(z0, z1, count)))


def _hedge(walls, x0, z0, x1, z1, high=0.95, deep=0.5, step=1.25):
    with walls.at(0.0, G, 0.0), walls.light(0.0):
        planting.box_hedge(walls, _line(x0, z0, x1, z1, step), high, deep)


def _fences(walls, kit):
    front, back = p.FRONT, p.BACK
    gap = 0.66
    kinds = ("wire", "pales", "pales", "hedge", "pales", "hedge", "wire", "pales")
    paints = ((WHITE, "own"), (SAND, "own"), (WHITE, "own"), (SAGE, "own"), ((1, 1, 1), "third"), (WHITE, "own"),
              ((1, 1, 1), "accent"),
              (TEAL, "own"))
    for i, (kind, (paint, by), gate) in enumerate(zip(kinds, paints, p.GATES)):
        for a, c in ((p.EDGES[i] + 0.1, gate - gap), (gate + gap, p.EDGES[i + 1] - 0.1)):
            if c - a < 0.3:
                continue
            if kind == "hedge":
                _hedge(walls, a, front, c, front, 0.62, 0.42)
            else:
                with _ground(kit, 0.0, front):
                    if kind == "wire":
                        huts.wire(kit, a, c, 0.82)
                    else:
                        huts.pales(kit, a, c, 0.78, paint, by)
        if i != 2:
            with _ground(kit, gate, front):
                huts.small_gate(kit, 1.1, 0.86, paint, by, (0.0, 62.0, 0.0, -38.0, 70.0, 0.0, 0.0, 30.0)[i])
    # Between neighbours.
    for x, kind in zip(p.EDGES, ("hedge", "wire", "hedge", "pales", "hedge", "wire", "pales", "hedge", "hedge")):
        if kind == "hedge":
            _hedge(walls, x, front + 0.2, x, back, 0.9, 0.46)
        else:
            with _ground(kit, x, (front + back) / 2, turn=90):
                long = (front - back) / 2
                if kind == "wire":
                    huts.wire(kit, -long, long, 0.9)
                else:
                    huts.pales(kit, -long, long, 0.85, WHITE if x < 0 else SAND)
    # Along the lane, with a way out of each plot.
    for x0, x1 in zip(p.EDGES, p.EDGES[1:]):
        for a, c in ((x0, x0 + 4.3), (x0 + 5.6, x1)):
            _hedge(walls, a, back, c, back, 1.15, 0.55)
    # Around the plots beyond the ends and in front of the camera.
    for s in (-1, 1):
        for z0, z1 in ((-15.4, -2.6 if s > 0 else 2.6), (2.6 if s > 0 else 5.4, 15.2)):
            _hedge(walls, s * 26.9, z0, s * 26.9, z1, 0.95, 0.5)
    _hedge(walls, 27.2, -9.9, 46.0, -9.9, 0.9)
    _hedge(walls, 27.2, 9.0, 34.4, 9.0, 0.9)
    _hedge(walls, 38.0, 9.0, 46.0, 9.0, 0.9)
    _hedge(walls, -46.0, -15.4, -37.0, -15.4, 0.9)
    _hedge(walls, -35.2, -15.4, -27.2, -15.4, 0.9)
    _hedge(walls, -34.9, 2.4, -27.4, 2.4, 0.8)
    for s in (-1, 1):
        for a, c in ((1.3, 12.0), (12.0, 24.0), (24.0, 34.4 if s > 0 else 35.0)):
            _hedge(walls, s * a, 26.5, s * c, 26.5, 0.95)
            _hedge(walls, s * a, 30.4, s * c, 30.4, 1.0)
        _hedge(walls, s * 45.6, -32.0, s * 45.6, 26.0, 1.05, 0.55)
        with _ground(kit, 0.0, 16.4):
            a, c = sorted((s * 1.1, s * 25.4))
            (huts.pales if s < 0 else huts.wire)(kit, a, c, 0.72)


# --- the eight plots -----------------------------------------------------------------------------------

def _bees(kit):
    x, z = p.SHEDS[0]
    with _ground(kit, x, z, turn=3):
        huts.cabin(kit, 3.0, 2.5, 2.0, 2.85, SAGE, door=0.0, windows=(), door_paint=(WHITE, "own"), roof=huts.FELT)
    tones = ((0.95, 0.84, 0.5), (0.6, 0.74, 0.8), (0.94, 0.93, 0.88), (0.88, 0.6, 0.5))
    for i, (hx, hz) in enumerate(((-38.9, -25.6), (-37.7, -26.0), (-36.5, -25.5), (-31.6, -25.9))):
        with _ground(kit, hx, hz, turn=kit.between(-9, 9)):
            huts.hive(kit, tones[i], 2 + (i == 1))
    with _ground(kit, -32.2, -28.2):
        o.water_butt(kit)
    with _ground(kit, -32.0, -23.2, turn=20):
        o.straw_bale(kit)
    with _ground(kit, -36.2, -23.0):
        o.bird_house(kit, (0.56, 0.7, 0.72), 1.7)


def _pumpkins(kit):
    x, z = p.SHEDS[1]
    with _ground(kit, x, z, turn=-2):
        huts.cabin(kit, 3.5, 2.8, 2.05, 3.1, by="first", door=0.1, windows=(-0.56, 0.68),
                   door_paint=((0.36, 0.45, 0.4), "own"), roof=huts.TILES,
                   size=0.62, tones=(planting.YELLOW, planting.APRICOT, planting.RED))
        with kit.at(0.0, 3.12, 0.1):
            huts.weathercock(kit)
    with _ground(kit, -25.1, -26.0, turn=8):
        o.pumpkin_heap(kit)
    with _ground(kit, -26.7, -23.4, turn=-10):
        o.scarecrow(kit)
    with _ground(kit, -22.6, -19.2, turn=-74):
        o.barrow(kit, True)
    with _ground(kit, -20.8, -28.2):
        o.water_butt(kit)
    with _ground(kit, -24.0, -23.6, turn=40):
        o.basket(kit)
    with _ground(kit, -24.2, -24.2, turn=-30):
        f.watering_can(kit, (0.56, 0.62, 0.62))


def _flowers(kit):
    x, z = p.SHEDS[2]
    with _ground(kit, x, z):
        huts.cabin(kit, 4.3, 3.0, 2.1, 3.35, by="second", door=0.0, windows=(-0.62, 0.62), veranda=1.35, size=0.66,
                   door_paint=(WHITE, "own"), roof=huts.SLATE, shutters=(WHITE, "own"))
        for s in (-1, 1):
            with kit.at(s * 1.72, 0.155, 1.0):
                yard.pot(kit, 0.3)
                with kit.at(0.0, 0.1, 0.0):
                    overflowing(kit, 0.26, dense=2.2)
        with kit.at(-1.3, 0.155, 0.55, turn=20):
            ashore.chair(kit, (WHITE, "own"))
    with _ground(kit, p.GATES[2], p.FRONT, scale=0.94):
        _arch(kit)
    for gx, gz, turn, kind in ((-13.95, -25.3, -22, 0), (-16.0, -24.9, 24, 1)):
        with _ground(kit, gx, gz, turn=turn):
            o.gnome(kit, kind)
    with _ground(kit, -17.1, -25.3):
        o.bird_house(kit, (0.9, 0.62, 0.5), 1.85)
    with _ground(kit, -13.9, -20.9, turn=-150):
        f.watering_can(kit, (0.86, 0.66, 0.3))
    with _ground(kit, -16.1, -20.75, turn=30):
        o.basket(kit)


def _arch(kit):
    """Roses over the gate of the plot with the flowers."""
    kit.density = 0.0
    bow = [(-0.78, 0.0), (-0.78, 1.5)] + [(-math.cos(a) * 0.78,
                                           1.5 + math.sin(a) * 0.72) for a in np.linspace(0.4, math.pi - 0.4, 6)] \
        + [(0.78, 1.5), (0.78, 0.0)]
    for z in (-0.28, 0.28):
        kit.use("plain", WHITE)
        kit.tube([(x, y, z) for x, y in bow], 0.022, 5)
    for x, y in bow[1:-1]:
        kit.tube([(x, y, -0.28), (x, y, 0.28)], 0.014, 4)
    for s in (-1, 1):
        half = [(s * abs(x), y, 0.06 * s) for x, y in bow[:5]] if s < 0 else [(x, y, 0.06) for x, y in bow[::-1][:5]]
        planting.climbing(kit, half, (planting.ROSE, planting.WHITE, planting.ROSE, planting.RED), dense=25, wide=0.21,
                          size=0.125, blooms=0.34)


def _vegetables(kit):
    x, z = p.SHEDS[3]
    with _ground(kit, x, z, turn=2):
        huts.cabin(kit, 3.1, 2.6, 2.0, 2.9, SAGE, door=-0.25, windows=(0.52,), door_paint=((0.36, 0.5, 0.42), "own"),
                   roof=huts.TILES)
    with _ground(kit, -5.9, -28.3):
        o.water_butt(kit)
    # The best of it on a table by the path, for the neighbours to see.
    with _ground(kit, -5.6, -26.95):
        kit.density = 0.0
        kit.use("timber", (0.8, 0.66, 0.48))
        kit.box((-0.75, 0.62, -0.28), (0.75, 0.67, 0.28), 0.0, 0)
        for s in (-1, 1):
            kit.beam((s * 0.55, 0.0, -0.26), (s * 0.55, 0.63, 0.22), 0.05, 0.05, 0.0)
            kit.beam((s * 0.55, 0.0, 0.26), (s * 0.55, 0.63, -0.22), 0.05, 0.05, 0.0)
        for i, dx in enumerate((-0.48, 0.02, 0.5)):
            with kit.at(dx, 0.67, 0.0, turn=i * 50, scale=0.9):
                if i == 1:
                    o._ball(kit, (0, 0, 0), 0.01, 1.0, 5, 4)
                    crops.cabbage(kit)
                else:
                    o.basket(kit, "mixed" if i else "red")
    with _ground(kit, -9.55, -28.0, turn=90):
        o.tools(kit)
    with _ground(kit, -4.2, -27.0):
        huts.cold_frame(kit, 1.5, 0.75)
    with _ground(kit, -7.4, -21.2, turn=100):
        o.barrow(kit)


def _family(kit):
    x, z = p.SHEDS[4]
    with _ground(kit, x, z):
        huts.cabin(kit, 4.6, 3.1, 2.15, 3.5, by="third", door=0.46, windows=(-0.42,), veranda=1.5,
                   door_paint=(WHITE, "own"), roof=huts.FELT,
                   size=1.0, tones=(planting.WHITE, planting.RED, planting.WHITE), pipe=True)
        with kit.at(-1.5, 0.155, 0.95, turn=14):
            ashore.chair(kit, (SAND, "own"))
    with _ground(kit, 7.5, -23.5, turn=-6):
        o.coffee_table(kit)
    with _ground(kit, 2.3, -21.9, turn=7):
        o.hammock(kit)
    for gx, gz, turn, kind in ((4.05, -19.8, 24, 2), (5.95, -25.6, -18, 1), (3.9, -25.5, 10, 0), (8.0, -20.2, -30, 0)):
        with _ground(kit, gx, gz, turn=turn):
            o.gnome(kit, kind)
    with _ground(kit, 7.3, -28.9, turn=-8):
        o.sand_pit(kit)
    tall = (5.1, 2.35, -26.75)
    for px, pz in ((9.35, -25.4), (9.3, -21.9)):
        with _ground(kit, px, pz):
            kit.density = 0.0
            kit.use("timber", (0.7, 0.56, 0.4))
            kit.tube([(0, -0.1, 0), (0, 2.75, 0)], 0.04, 6)
    o.bunting(kit, tall, (9.35, 2.7, -25.4), 0.3, 12)
    o.bulbs(kit, (5.1, 2.3, -26.7), (9.3, 2.66, -21.9), 0.42, 13)
    with _ground(kit, 0.75, -26.2, turn=-60):
        f.watering_can(kit, (0.8, 0.36, 0.28))
    with _ground(kit, 2.9, -19.5, turn=40):
        junk.football(kit, 0.13)


def _glass(walls, kit):
    for x in GLASS:
        with b.both(walls, kit, x, G, -23.5):
            huts.glasshouse(walls, kit)
    x, z = p.SHEDS[5]
    with _ground(kit, x, z):
        huts.cabin(kit, 2.8, 2.4, 2.0, 2.8, (0.38, 0.5, 0.44), door=0.0, windows=(),
                   door_paint=((0.86, 0.72, 0.4), "own"), roof=huts.FELT)
    with _ground(kit, 15.0, -26.2):
        o.hand_pump(kit)
    for cx, cz, turn, tone in ((14.15, -22.9, -30, (0.56, 0.62, 0.62)), (15.95, -24.6, 200, (0.4, 0.55, 0.45))):
        with _ground(kit, cx, cz, turn=turn):
            f.watering_can(kit, tone)
    # Clay pots on a bench of boards, some of them in flower.
    with _ground(kit, 15.95, -22.9, turn=-90):
        kit.density = 0.0
        kit.use("timber", (0.74, 0.62, 0.46))
        for y, z0 in ((0.28, 0.2), (0.56, -0.12)):
            kit.box((-0.8, y, z0 - 0.15), (0.8, y + 0.035, z0 + 0.15), 0.0, 0)
        for s in (-0.7, 0.7):
            kit.box((s - 0.03, 0.0, -0.25), (s + 0.03, 0.56, -0.2), 0.0, 1)
            kit.box((s - 0.03, 0.0, 0.28), (s + 0.03, 0.28, 0.33), 0.0, 1)
        for i in range(8):
            with kit.at(-0.62 + (i % 4) * 0.4 + 0.1 * (i // 4), (0.315, 0.595)[i // 4], (0.2, -0.12)[i // 4]):
                yard.pot(kit, 0.2)
                if i % 3 != 2:
                    with kit.at(0.0, -0.02, 0.0, scale=0.7):
                        overflowing(kit, 0.16, dense=2.2)
    for kx, kz in ((11.2, -30.4), (18.7, -30.4)):
        with _ground(kit, kx, kz):
            huts.cold_frame(kit, 1.7, 0.95)
    with _ground(kit, 17.1, -30.6, turn=35):
        o.barrow(kit)


def _hens(kit):
    with _ground(kit, 23.0, -27.2, turn=-4):
        huts.hen_house(kit)
    for x0, z0, x1, z1 in ((20.8, -21.2, 26.5, -21.2), (20.8, -27.6, 21.9, -27.6), (24.6, -27.6, 26.5, -27.6)):
        with _ground(kit, 0.0, z0):
            huts.wire(kit, x0, x1, 1.0)
    with _ground(kit, 26.5, -24.4, turn=90):
        huts.wire(kit, -3.2, 3.2, 1.0)
    white, brown, grey, black = (0.94, 0.92, 0.86), (0.72, 0.4, 0.22), (0.6, 0.58, 0.56), (0.26, 0.25, 0.27)
    for x, z, turn, tone, pecks in ((22.1, -23.6, 30, white, True), (23.6, -22.4, 190, brown, True),
                                    (25.3, -23.2, 120, brown, False),
                                    (24.5, -25.2, 250, grey, True), (21.7, -25.4, 340, black, False),
                                    (25.6, -26.0, 80, white, False),
                                    (23.1, -24.5, 300, brown, False)):
        with _ground(kit, x, z):
            o.hen(kit, turn, tone, pecks)
    with _ground(kit, 22.9, -22.0):
        o.hen(kit, 200, (0.86, 0.5, 0.2), False, True)
    with _ground(kit, 21.4, -22.2):
        kit.density = 0.0
        kit.use("steel", (0.66, 0.68, 0.68))
        kit.turned([(0.0, 0.0), (0.22, 0.0), (0.25, 0.1), (0.235, 0.1), (0.2, 0.03), (0.0, 0.03)], 12)
    x, z = p.SHEDS[6]
    with _ground(kit, x, z, turn=-3):
        huts.cabin(kit, 3.3, 2.6, 2.0, 2.95, by="accent", door=0.06, windows=(-0.62, 0.66), size=0.6,
                   door_paint=(WHITE, "own"), roof=huts.TILES)
    for cx in (22.2, 23.9):
        with _ground(kit, cx, -30.2):
            yard.compost(kit)
    with _ground(kit, 25.5, -29.0, turn=-20):
        o.straw_bale(kit)
    # Against the apple tree, which every one of these grounds has.
    with _ground(kit, 24.75, -23.1, turn=24, tilt=-14):
        yard.ladder(kit, 2.5)
    with _ground(kit, 25.5, -22.0, turn=70):
        o.basket(kit, "red")


def _last(kit):
    x, z = p.SHEDS[7]
    with _ground(kit, x, z):
        huts.cabin(kit, 3.3, 2.6, 2.0, 2.9, TEAL, door=-0.1, windows=(0.62,), door_paint=(SAND, "own"), roof=huts.FELT,
                   size=0.62)
    with _ground(kit, 37.9, -28.8):
        yard.compost(kit)
    with _ground(kit, 33.0, -28.4):
        o.water_butt(kit)
    with _ground(kit, 36.0, -23.6, turn=-60):
        o.barrow(kit)
    with _ground(kit, 31.0, -29.0, turn=60):
        huts.cold_frame(kit, 1.5)


# --- further out -----------------------------------------------------------------------------------------

def _ends(kit):
    """The plots beside the cage, and the place for the cars."""
    for x, z, turn, paint, by, more in (
            (-39.2, -10.0, 90, (0.9, 0.84, 0.66), "own",
             dict(board=0.26, door=0.1, windows=(-0.6, 0.66), size=0.6, roof=huts.TILES)),
            (-39.2, -1.2, 90, (1, 1, 1), "second", dict(board=0.26, door=-0.4, windows=(0.45,), veranda=1.2)),
            (-39.2, 8.4, 90, (1, 1, 1), "accent", dict(board=0.26, door=0.0, windows=()))):
        with _ground(kit, x, z, turn=turn):
            huts.cabin(kit, 3.3, 2.6, 2.05, 3.0, paint, by, **more)
    with _ground(kit, 45.0, -12.6, turn=-90):
        huts.cabin(kit, 3.0, 2.4, 2.0, 2.85, OCHRE, door=-0.3, windows=(0.5,), roof=huts.FELT, board=0.3)
    with _ground(kit, 42.6, 3.6, turn=-90):
        o.bays(kit)
    for x, z, turn, paint in ((29.9, -3.4, 84, (0.3, 0.46, 0.5)), (29.95, -4.5, 97, (0.62, 0.3, 0.25))):
        with _ground(kit, x, z, turn=turn):
            afloat.bicycle(kit, paint)
    with _ground(kit, -35.0, -4.9, turn=90):
        o.scarecrow(kit)
    with _ground(kit, -30.8, 3.4):
        o.bird_house(kit)
    with _ground(kit, 31.0, -8.7, turn=6):
        o.barrow(kit)
    for x, z in ((-26.2, 2.0), (-20.6, -16.3), (21.2, -16.3)):
        with _ground(kit, x, z):
            cargo.bin_(kit)
    for x, z in p.LANTERNS:
        with _ground(kit, x, z):
            ashore.lantern(kit)
    # In front of the camera's feet nothing is taller than a cold frame.
    for x, z in ((-23.6, 19.0), (23.6, 19.0), (-23.6, 24.4)):
        with _ground(kit, x, z, turn=180):
            huts.cold_frame(kit, 1.6)
    for x, z, turn in ((-1.5, 20.4, 20), (11.7, 18.6, 200), (1.6, 22.6, 90)):
        with _ground(kit, x, z, turn=turn):
            f.watering_can(kit, ((0.56, 0.62, 0.62), (0.8, 0.36, 0.28), (0.4, 0.55, 0.45))[int(abs(x)) % 3])
    with _ground(kit, 11.6, 21.4, turn=4):
        o.barrow(kit)
    with _ground(kit, -11.7, 20.3, turn=-30):
        o.basket(kit)
    for x, z, turn, kind in ((-1.5, 17.0, 20, 1), (1.5, 17.0, -20, 0)):
        with _ground(kit, x, z, turn=turn):
            o.gnome(kit, kind)
    # A cat on the way home along the path.
    with _ground(kit, 9.4, -16.2, turn=-60):
        junk.cat(kit)


def _others(walls, kit):
    """The sheds of the next allotments."""
    kit.coarse = walls.coarse = True
    looks = ((OCHRE, "own"), ((1, 1, 1), "first"), (SAGE, "own"), ((1, 1, 1), "third"), (WHITE, "own"),
             ((1, 1, 1), "second"),
             ((1, 1, 1), "accent"), (TEAL, "own"))
    roofs = (huts.FELT, huts.TILES, huts.FELT, huts.SLATE)
    spots = [(-28.8 + i * 11.2, 36.6 + 0.8 * (i % 2), 180) for i in range(6)]
    spots += [(s * (64.0 + i % 2), z, -90 * s) for s in (-1, 1) for i, z in enumerate((-22.0, -2.0))]
    for i, (x, z, turn) in enumerate(spots):
        paint, by = looks[(i * 3) % 8]
        with _ground(kit, x, z, turn=turn + 4 * math.sin(i * 2.3)):
            huts.far_cabin(kit, 3.2, 2.6, 2.05, 2.9 + 0.2 * (i % 3), paint, by, roofs[i % 4])
    for i in range(7):
        x = -34.4 + i * 11.2
        _hedge(walls, x, 30.8, x, 49.0, 0.95, 0.5, 4.5)
    for s in (-1, 1):
        for z in (-18.2, -4.6, 8.6, 22.5):
            _hedge(walls, s * 46.5, z, s * 67.0, z, 1.0, 0.5, 5.0)
    kit.coarse = walls.coarse = False


# --- the terraces ------------------------------------------------------------------------------------------

WASHING = (
    [("sheet", 0.28, (0.95, 0.94, 0.9)), ("towel", 0.66, (0.9, 0.72, 0.42)), ("shirt", 0.88, (0.6, 0.72, 0.78))],
    [("shirt", 0.14, (0.86, 0.5, 0.42)), ("trousers", 0.36, (0.42, 0.48, 0.58)), ("small", 0.56, (0.95, 0.93, 0.86)),
     ("sheet", 0.8, (0.7, 0.8, 0.82))],
    [("small", 0.16, (0.95, 0.8, 0.44)), ("small", 0.34, (0.56, 0.68, 0.5)), ("towel", 0.56, (0.94, 0.92, 0.86)),
     ("towel", 0.8, (0.84, 0.56, 0.48))])


class Rendered(Kit):
    """Walls of houses whose bricks are under plaster."""

    def use(self, layer, *paint, **more):
        return super().use("plaster" if layer == "brick" else layer, *paint, **more)

    def light(self, density):
        # Smooth walls show more of their light than bricks do.
        return super().light(density * 2.0)

    def join(self, other):
        """Puts all of it into another kit, to be drawn at once with that."""
        other._loops += [loops + other._count for loops in self._loops]
        other._chart += [np.where(chart < 0, chart, chart + len(other.charts)) for chart in self._chart]
        other.charts += self.charts
        other._count += self._count
        for mine, its in ((self._points, other._points), (self._sizes, other._sizes), (self._uv, other._uv),
                          (self._light, other._light), (self._look, other._look)):
            its += mine


def _terraces(walls, fronts, kit):
    """The backs of two rows of houses in bright paint, each with its yard.
    Most are plastered, a few show their bricks."""
    tones = (("wall", (1, 1, 1)), ("wall_2", (1, 1, 1)), ("own", (0.97, 0.94, 0.86)), ("wall", (1.0, 0.98, 0.94)),
             ("own", (0.95, 0.82, 0.62)),
             ("wall_2", (0.97, 1.0, 1.0)))
    seed = 0
    for x0, x1 in p.ROWS:
        count = round((x1 - x0) / 6.2)
        wide = (x1 - x0) / count
        for i in range(count):
            x = x0 + (i + 0.5) * wide
            by, paint = tones[seed % 6]
            side = 1 if seed % 2 else -1
            skin = fronts
            if seed % 7 == 4:
                skin, by, paint = walls, "own", (0.93, 0.74, 0.62)
            with b.both(skin, kit, x, 0.0, p.HOMES):
                backs.terrace_house(skin, kit, wide, 240 + seed, by, paint, side if seed % 5 else 0)
            if i:
                backs.chimney(walls, kit, x - wide / 2, p.HOMES - 4.5, 9.7)
            _yard(walls, kit, x, wide, seed)
            seed += 1
        for at, turn in ((x0, -90), (x1, 90)):
            with fronts.at(0.0, 0.0, p.HOMES):
                backs.row_end(fronts, at, 5.5, 9.0, turn, "wall" if turn < 0 else "wall_2")


def _yard(walls, kit, x, wide, seed):
    """What lies between the back of a house and the lane."""
    half, z = wide / 2, p.WALL
    with b.both(walls, kit, x, G, z):
        gate = -half + 1.0
        if seed % 3 == 2:
            yard.boards(kit, gate + 0.6, half, 1.4, ((0.72, 0.78, 0.7), (0.8, 0.7, 0.56))[seed % 2])
        else:
            yard.low_wall(walls, kit, gate + 0.6, half, 1.15)
        with kit.at(gate, 0.0, 0.0):
            huts.small_gate(kit, 1.0, 1.2, ((0.4, 0.55, 0.5), SAND, (0.72, 0.36, 0.3), WHITE)[seed % 4])
    kit.density = 0.0
    with kit.at(x + half, G, (z + p.HOMES) / 2, turn=90):
        kit.use("timber", ((0.78, 0.7, 0.58), (0.66, 0.7, 0.62))[seed % 2])
        kit.box((-4.6, 0.0, -0.03), (4.6, 1.35, 0.03), 0.0, 0)
    if seed % 4 != 1:
        o.washing(kit, x - half + 0.7, x + half - 0.9, -39.6 - 0.7 * (seed % 2), WASHING[seed % 3])
    else:
        with _ground(kit, x + 0.9, -38.8, turn=-8):
            yard.shed(kit, 2.3, 1.8, 1.85, 2.3, ((0.56, 0.62, 0.5), (0.72, 0.5, 0.38))[seed % 2], layer="plain")
    with _ground(kit, x + half - 0.9, -37.7):
        homes.bush(kit, 0.62, homes.ROSES[seed % len(homes.ROSES)] if seed % 2 else None, 14)
    with _ground(kit, x - half + 1.6, -45.4):
        homes.bed(kit, 1.6, 0.4, 0.3, 0.4)


def _town(walls, kit):
    """Houses further away, and the church between the two rows."""
    kit.coarse = walls.coarse = True
    kit.asleep = 0.5
    for s, seed in ((-1, 840), (1, 860)):
        with b.both(walls, kit, s * p.END_HOMES, 0.0, 0.0, turn=-90 * s):
            homes.row(walls, kit, -20.0, 42.0, seed, near=False, flat=True, density=1.0, gardens=False, first=3)
    with b.both(walls, kit, 0.0, 0.0, p.NEAR_HOMES, turn=180):
        homes.row(walls, kit, -32.0, 32.0, 880, near=False, flat=True, density=0.8, gardens=False, first=5)
    x, z = p.CHURCH
    with b.both(walls, kit, x, 0.0, z):
        b.spire(walls, kit, 25.0)
        with walls.light(1.0):
            b.wall(walls, 2.4, 15.0, 0.0, 6.2, [(3.9 + i * 2.7, 2.0, 5.1 + i * 2.7, 5.0) for i in range(4)], z=2.9,
                   paint=b.BRICK[1])
        for i in range(4):
            b.pane(kit, 3.9 + i * 2.7, 2.0, 5.1 + i * 2.7, 5.0, 2.75, "lit")
        backs.slope(kit, 2.4, 15.2, 6.2, 10.4, 2.9, -0.6, density=1.0)
    with b.both(walls, kit, 0.0, G, -66.0):
        for x0, x1 in ((6.0, 12.5), (14.9, 31.0)):
            yard.low_wall(walls, kit, x0, x1, 1.0)
    # Hedges between the fields.
    for x0, z0, x1, z1 in ((-150.0, -104.0, -12.0, -100.0), (40.0, -100.0, 150.0, -108.0),
                           (-104.0, -98.0, -108.0, 60.0),
                           (106.0, -98.0, 110.0, 64.0), (-140.0, 84.0, 140.0, 88.0), (-46.0, -106.0, -50.0, -190.0),
                           (66.0, -110.0, 74.0, -200.0),
                           (-112.0, 10.0, -200.0, 16.0), (114.0, -12.0, 210.0, -18.0), (20.0, 92.0, 24.0, 180.0)):
        _hedge(walls, x0, z0, x1, z1, 1.9, 1.6, 24.0)
    kit.coarse = walls.coarse = False
    kit.asleep = 0.0


def build():
    """All kits with the set of materials each uses."""
    paving = Kit("Paving", seed=3)
    diggings.ground(paving)
    walls, plots_ = Kit("PlotWalls", seed=5), Kit("Plots", seed=7)
    plots_.asleep = 0.3
    diggings.boards(plots_)
    _fences(walls, plots_)
    for part in (_bees, _pumpkins, _flowers, _vegetables, _family, _hens, _last, _ends):
        part(plots_)
    _glass(walls, plots_)
    far_walls, fronts, far = Kit("HomeWalls", seed=9), Rendered("HomeFronts", seed=10), Kit("Homes", seed=11)
    far.asleep = 0.4
    _others(far_walls, far)
    _terraces(far_walls, fronts, far)
    _town(far_walls, far)
    fronts.join(far)
    return [(paving, "ground"), (walls, "ground"), (plots_, "things"), (far_walls, "ground"), (far, "things")]


## Kits that throw no shadow in the evening: the houses at the end the sun
## sets behind would shade everything.
TALL = ("HomeWalls", "Homes")


def stand_ins():
    """What throws light without being part of the place: the pitch."""
    x, z = p.CAGE_X, p.CAGE_Z
    mesh = bpy.data.meshes.new("pitch")
    mesh.from_pydata([(-x, -z, 0.0), (x, -z, 0.0), (x, z, 0.0), (-x, z, 0.0)], [], [(0, 1, 2, 3)])
    layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
    layer.data.foreach_set("color", [0.16, 0.26, 0.08, 1.0])
    thing = bpy.data.objects.new("pitch", mesh)
    bpy.context.scene.collection.objects.link(thing)
    return [thing]


# --- what the game puts up ---------------------------------------------------------------------------------

def growing():
    """The fruit tree: its wood, its leaves and its apples."""
    wood, leaves, apples = Kit("FruitWood", seed=60), Kit("FruitLeaves", seed=70), Kit("Apples", seed=80)
    crops.fruit_tree(wood, leaves, apples)
    return wood, leaves, apples


def plants():
    out = []
    for i, (name, make) in enumerate(crops.KINDS.items()):
        kit = Kit(name, seed=90 + i)
        make(kit)
        out.append(kit)
    return out


def tufts():
    """Where everything grows, for the game: x and z in centimetres, a turn in
    degrees, a size and a tone in percent, and how high the earth lies there."""
    rng = np.random.default_rng(83)
    found = {"Grass": [], **{name: [] for name in crops.KINDS}}

    def put(kind, x, z, low=88, high=112, turn=None, tone=None, lies=-3):
        found[kind].append([round(x * 100), round(z * 100),
                            int(rng.integers(0, 360)) if turn is None else round(turn) % 360,
                            int(rng.integers(low, high)), int(rng.integers(0, 100)) if tone is None else tone, lies])

    # The rows of the beds.
    facing = {"Sunflower": 16, "Leek": 18, "Maize": 35}
    for x0, x1, z0, z1, rows, boards in p.BEDS:
        lies = round(100 * (G + (diggings.BOARDED if boards else diggings.HEAPED))) - 1
        for j, kind in enumerate(rows):
            apart = crops.APART[kind]
            room = x1 - x0 - min(apart, 0.34)
            count = max(1, round(room / apart) + 1) if room > apart * 0.6 else 1
            z = z0 + (z1 - z0) * (j + 0.5) / len(rows)
            shift = apart * 0.25 * (1 if j % 2 else -1) if count > 2 else 0.0
            for i in range(count):
                x = (x0 + x1) / 2 + ((i - (count - 1) / 2) * room / max(count - 1, 1) if count > 1 else 0.0) + shift
                x = min(max(x, x0 + 0.1), x1 - 0.1)
                if rng.random() < 0.025:
                    continue
                turn = rng.uniform(-facing[kind], facing[kind]) if kind in facing else None
                # Every other row of lettuce is a red one.
                tone = int(rng.integers(0, 20)) + (0 if j % 2 else 70) if kind == "Lettuce" else None
                put(kind, x + rng.uniform(-0.04, 0.04), z + rng.uniform(-0.04, 0.04), 86, 114, turn, tone, lies)

    def free(x, z, more=0.05):
        ok = not (p.on_way(x, z, more) or p.in_bed(x, z, more))
        for sx, sz in p.SHEDS:
            ok = ok and not (abs(x - sx) < 2.5 and -3.3 < z - sz < 0.1)
        return ok and not any(abs(x - at) < 1.5 and -28.8 < z < -23.4 for at in GLASS)

    def strew(kind, count, box, low=60, high=110, more=0.05):
        for _ in range(count):
            x, z = rng.uniform(box[0], box[1]), rng.uniform(box[2], box[3])
            if free(x, z, more):
                put(kind, x, z, low, high)

    strew("Grass", 190, (-32.0, 32.0, -16.85, -15.8), 55, 105)
    strew("Grass", 360, (-36.0, 36.0, -32.2, -17.1), 55, 105)
    strew("Grass", 130, (-26.0, 26.0, 15.8, 22.9), 50, 90)
    strew("Grass", 90, (-46.0, 46.0, -46.0, -36.9), 60, 120)
    for s in (-1, 1):
        strew("Grass", 90, (*sorted((s * 26.2, s * 36.0)), -15.0, 6.0), 60, 110)
    # It grows longer under the fences, where no mower gets to.
    for i, x in enumerate(p.EDGES):
        for _ in range(16):
            put("Grass", x + rng.choice((-1, 1)) * rng.uniform(0.05, 0.3), rng.uniform(-32.0, -17.2), 80, 140)
    for _ in range(110):
        x = rng.uniform(-40.0, 40.0)
        if min(abs(x - g) for g in p.GATES) > 0.7:
            put("Grass", x, p.FRONT + rng.choice((-1, 1)) * rng.uniform(0.02, 0.22), 75, 130)
    strew("Meadow", 130, (-39.6, -30.5, -32.0, -21.8), 80, 130)
    strew("Meadow", 50, (-45.5, -27.5, -15.2, 15.0), 70, 115)
    strew("Meadow", 40, (27.5, 45.0, -15.0, -9.0), 70, 115)
    strew("Meadow", 30, (10.0, 22.0, -58.0, -46.8), 90, 140)
    strew("Meadow", 40, (-26.0, 26.0, 22.1, 26.2), 50, 80)
    for _ in range(60):
        x = rng.uniform(-40.0, 40.0)
        if min(abs(x - g) for g in p.GATES) > 1.0:
            put("Meadow", x, p.FRONT + rng.uniform(0.15, 0.55), 50, 85)
    return found
