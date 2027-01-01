# SPDX-License-Identifier: GPL-2.0-or-later
"""The neighbours across the street, whose roofs one looks down on: a studio
under teeth of glass, a garden with lights, an old house with a turret, a
hotel. Imported by rooftop_gathered.py."""
import math

import numpy as np

import ashore
import backs
import buildings as b
import homes
import market_hall as hall
import rooftop_city as city
import rooftop_plan as p
import rooftop_things as things
import yard
from market_houses import _flat, lath

WHITE = (0.93, 0.91, 0.86)


def atelier(walls, kit):
    """A workshop of brick. The light falls in through a roof like a saw, and
    at dusk it falls out again."""
    x0, x1, z0, z1, top = p.ATELIER
    box = (x0, x1, z0, z1)
    look = ("brick", "wall", (1.0, 0.95, 0.9))
    city.shell(walls, kit, box, p.STREET, top, look, "fblr", 0.9, 1.6, ("felt", (0.8, 0.8, 0.84)), 4.0)
    for s in "flr":
        with city.side((kit,), box, s) as half:
            floors = city.rows_of(p.STREET + 1.0, top - 0.2, 4.3)
            city.panes(kit, half, floors, max(3, round(2 * half / 3.4)), 2.5, 2.7, 0.9, 1)
            city.cornice(kit, half, top + 0.9, 0.35)
    teeth, deep, rise = 3, 4.6, 2.5
    a, c = x0 + 1.0, x1 - 1.0
    for i in range(teeth):
        f = z1 - 1.6 - i * deep
        e = f - deep
        y = top + 0.45
        for turn, x in ((1, c), (-1, a)):
            walls.use("brick", look[2], look[1])
            ring = [(x, top, f), (x, top, e), (x, y, e), (x, y + rise, f)]
            with walls.light(4.0):
                flat = [(f - q[2], q[1]) for q in ring]
                walls.add(ring if turn > 0 else ring[::-1], [[0, 1, 2, 3]], flat if turn > 0 else flat[::-1],
                          [(u, v - top) for u, v in (flat if turn > 0 else flat[::-1])], [0], [(deep, rise + 0.5)])
        kit.density = 0.0
        kit.use("plaster", (0.84, 0.82, 0.77))
        _wall_z(kit, a, c, top, y, f)
        bays = 9
        for k in range(bays):
            u, v = a + (c - a) * k / bays, a + (c - a) * (k + 1) / bays
            for h0, h1 in ((0.0, 0.5), (0.5, 1.0)):
                if kit.between(0.0, 1.0) < 0.1:
                    kit.use("plain", (0.3, 0.0, 0.0), "glass")
                else:
                    kit.use("plain", (kit.between(0.1, 0.3), kit.between(0.05, 0.7), kit.between(0.0, 0.6)), "lit")
                _wall_z(kit, u, v, y + rise * h0, y + rise * h1, f)
        kit.use("steel", (0.34, 0.4, 0.4))
        for k in range(bays + 1):
            x = a + (c - a) * k / bays
            kit.box((x - 0.04, y, f - 0.02), (x + 0.04, y + rise, f + 0.06), 0.0, 1)
        for h in (0.0, 0.5, 1.0):
            kit.box((a - 0.05, y + rise * h - 0.05, f - 0.02), (c + 0.05, y + rise * h + 0.05, f + 0.08), 0.0, 0)
        kit.use("sheet", (0.62, 0.64, 0.66))
        with kit.light(3.0):
            kit.surface([[(a - 0.15, y + rise + 0.06, f + 0.12), (a - 0.15, y + 0.02, e)],
                         [(c + 0.15, y + rise + 0.06, f + 0.12), (c + 0.15, y + 0.02, e)]])
    kit.density = 0.0
    # A tank on the stairs at the back.
    tx, tz = x0 + 3.2, z0 + 2.6
    walls.use("brick", look[2], look[1])
    with walls.light(3.0):
        walls.box((tx - 2.0, top, tz - 1.9), (tx + 2.0, top + 2.5, tz + 1.9), 0.0, 1)
    kit.use("concrete", city.STONE)
    kit.box((tx - 2.1, top + 2.5, tz - 2.0), (tx + 2.1, top + 2.66, tz + 2.0), 0.0, 0)
    with kit.at(tx, top + 2.66, tz):
        things.tank(kit, 1.5, 2.6, 1.9, near=False)
    for x, z in ((x1 - 1.9, z0 + 1.6), (x1 - 4.2, z0 + 1.5)):
        with kit.at(x, top, z):
            things.fan(kit, 0.6, 1.25)
    backs.chimney(walls, kit, x1 - 7.0, z0 + 0.9, top + 2.9, 1.5, 4)


def _wall_z(kit, x0, x1, y0, y1, z):
    kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
            [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


def shrub(kit, size, flowers=None, count=10):
    homes.bush(kit, size, flowers, count)


def planter(kit, size=0.42, high=0.55):
    """A tub of boards with earth in it: the game plants a small tree there."""
    kit.density = 0.0
    kit.use("timber", (0.55, 0.44, 0.34)).shade(0.08)
    kit.box((-size, 0.0, -size), (size, high, size), 0.0, 0)
    kit.use("bark", (0.5, 0.4, 0.3))
    kit.add([(-size + 0.05, high + 0.01, size - 0.05), (size - 0.05, high + 0.01, size - 0.05),
             (size - 0.05, high + 0.01, 0.05 - size),
             (0.05 - size, high + 0.01, 0.05 - size)], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])


def garden(walls, kit):
    """A house whose people have brought the garden up: a lawn, a pergola
    under strings of bulbs, a greenhouse, tables."""
    x0, x1, z0, z1, top = p.GARDEN
    box = (x0, x1, z0, z1)
    city.shell(walls, kit, box, p.STREET, top, ("plaster", "wall_2", (1, 1, 1)), "fblr", 0.55, 1.2,
               ("flags", (0.9, 0.86, 0.78)), 7.0)
    for s in "flr":
        with city.side((kit,), box, s) as half:
            floors = city.rows_of(p.STREET + 3.4, top - 0.2, 3.1)
            city.panes(kit, half, floors, max(3, round(2 * half / 2.7)), 1.25, 1.75, 0.8, 1)
            city.band(kit, half, top - 0.25, 0.3, 0.16)
            city.band(kit, half, p.STREET + 3.5, 0.3, 0.16)
            city.panes(kit, half, [p.STREET], max(3, round(half / 2)), 3.0, 2.5, 0.4, 0)
    # A lawn of two beds with a path between.
    for a, c, e, f in ((x0 + 1.0, x0 + 6.2, z1 - 8.4, z1 - 1.2), (x0 + 1.0, x0 + 6.2, z0 + 1.2, z0 + 8.2)):
        walls.use("lawn", (0.9, 1.0, 0.85))
        with walls.light(6.0):
            flat = [(0, 0), (c - a, 0), (c - a, f - e), (0, f - e)]
            walls.add([(a, top + 0.16, f), (c, top + 0.16, f), (c, top + 0.16, e), (a, top + 0.16, e)], [[0, 1, 2, 3]],
                      flat, flat, [0],
                      [(c - a, f - e)])
        kit.use("timber", (0.62, 0.5, 0.38))
        for low, high in (((a - 0.08, top, f), (c + 0.08, top + 0.22, f + 0.08)),
                          ((a - 0.08, top, e - 0.08), (c + 0.08, top + 0.22, e)),
                          ((a - 0.08, top, e), (a, top + 0.22, f)), ((c, top, e), (c + 0.08, top + 0.22, f))):
            kit.box(low, high, 0.0)
    flowers = [(0.9, 0.55, 0.62), (0.95, 0.9, 0.82), (0.66, 0.54, 0.82), None, (0.95, 0.76, 0.34), None]
    for i, (x, z, size) in enumerate(((1.7, -2.0, 0.55), (2.9, -2.4, 0.42), (1.6, -5.6, 0.6), (4.9, -7.6, 0.5),
                                      (1.8, -12.8, 0.6),
                                      (3.2, -18.2, 0.7), (5.2, -13.2, 0.5), (1.7, -17.6, 0.55))):
        with kit.at(x0 + x, top + 0.14, z1 + z):
            shrub(kit, size, flowers[i % 6])
    for x, z in p.GARDEN_TREES:
        with kit.at(x, top, z):
            planter(kit)
    # The pergola: posts, beams, leaves that climb over it, light below.
    px0, px1, pz0, pz1, high = x0 + 7.2, x0 + 11.9, z1 - 10.6, z1 - 4.2, 2.5
    kit.density = 0.0
    kit.use("timber", (0.86, 0.82, 0.74))
    for x in (px0, px1):
        for z in (pz0, (pz0 + pz1) / 2, pz1):
            kit.box((x - 0.07, top, z - 0.07), (x + 0.07, top + high, z + 0.07), 0.0, 1)
        kit.box((x - 0.05, top + high, pz0 - 0.3), (x + 0.05, top + high + 0.16, pz1 + 0.3), 0.0, 2)
    for z in np.linspace(pz0 - 0.15, pz1 + 0.15, 11):
        kit.box((px0 - 0.35, top + high + 0.16, z - 0.03), (px1 + 0.35, top + high + 0.28, z + 0.03), 0.0, 0)
    for i in range(46):
        t = (i + 0.5) / 46
        x = px0 + (px1 - px0) * (t * 7.0 % 1.0)
        z = pz0 + (pz1 - pz0) * (0.05 + 0.5 * t)
        r = kit.between(0.13, 0.24)
        kit.use("moss", (0.56, 0.74, 0.46)).shade(0.2)
        with kit.at(x, top + high + kit.between(0.2, 0.4), z, turn=i * 40):
            kit.turned([(r * 0.6, -r * 0.6), (r, 0.0), (0.0, r * 0.7)], 6)
    for z in (pz1 - 1.3, pz0 + 1.8):
        with kit.at((px0 + px1) / 2, top, z):
            ashore.table(kit, (WHITE, "own"), chairs=(20, 140, 260), cups=False)
    corners = [(px0, pz1), (px1, pz1), (px0, pz0), (px1, pz0)]
    for i, j in ((0, 1), (0, 3), (1, 2), (2, 3)):
        q, r = corners[i], corners[j]
        things.string(kit, (q[0], top + high - 0.05, q[1]), (r[0], top + high - 0.05, r[1]), 0.3, 8)
    # From the pergola to poles at the front.
    for x, z in ((x0 + 0.7, z1 - 0.8), (x1 - 0.7, z1 - 0.8)):
        kit.use("timber", (0.7, 0.62, 0.5))
        kit.tube([(x, top, z), (x, top + 3.1, z)], 0.045, 6)
    for q, r in (((x0 + 0.7, z1 - 0.8), (x1 - 0.7, z1 - 0.8)), ((x0 + 0.7, z1 - 0.8), (px0, pz1)),
                 ((x1 - 0.7, z1 - 0.8), (px1, pz1))):
        things.string(kit, (q[0], top + 3.05, q[1]), (r[0], top + (3.05 if r[1] > z1 - 1 else high), r[1]), 0.5, 12)
    with kit.at(x1 - 2.3, top, z0 + 6.2):
        yard.greenhouse(kit, 2.6, 3.6, 1.6, 2.5)
        kit.use("plain", (0.1, 0.3, 0.6), "lit")
        _flat(kit, -1.2, 0.34, 1.2, 1.5, -1.8)
    # Glass and steel around it, so that nobody falls.
    w = 0.15
    for q, r in (((x0 + w, z1 - w), (x1 - w, z1 - w)), ((x1 - w, z1 - w), (x1 - w, z0 + w)),
                 ((x0 + w, z0 + w), (x0 + w, z1 - w))):
        things.rail(kit, q, r, top + 0.55, 0.6, 2.4, rows=2)
    # A hut over the stairs, with a bench before it.
    hx, hz = x0 + 9.2, z0 + 1.9
    kit.use("plaster", (1, 1, 1), "wall_2")
    with kit.light(3.0):
        kit.box((hx - 1.9, top, hz - 1.5), (hx + 1.9, top + 2.6, hz + 1.5), 0.0, 1)
    kit.use("steel", things.ZINC)
    kit.box((hx - 2.05, top + 2.6, hz - 1.65), (hx + 2.05, top + 2.74, hz + 1.75), 0.0, 0)
    with kit.at(hx, top, hz + 1.5):
        kit.use("plain", (0.35, 0.45, 0.42))
        _flat(kit, -1.0, 0.0, -0.05, 2.1, 0.02)
        kit.use("plain", (0.12, 0.1, 0.7), "lit")
        _flat(kit, 0.35, 0.9, 1.4, 2.0, 0.02)


def mansion(walls, kit):
    """An old house with a roof of slates and a round turret at the corner of
    the boulevard."""
    x0, x1, z0, z1, top = p.MANSION
    box = (x0, x1, z0, z1)
    look = ("plaster", "own", (0.84, 0.77, 0.64))
    city.old(walls, kit, box, top, look, "flr", 1, density=1.2, rim=0.0)
    city.mansard(kit, box, top, 3.3, (0.6, 0.63, 0.7), "flb")
    r = 2.1
    with kit.at(x1 - 0.5, 0.0, z1 - 0.5):
        with kit.light(1.2):
            kit.use("plaster", look[2])
            kit.turned([(r, p.STREET + 5.0), (r, top + 2.6)], 20)
        kit.density = 0.0
        for i, y in enumerate(city.rows_of(p.STREET + 4.0, top + 2.5, 3.3)):
            kit.use("concrete", city.STONE)
            kit.turned([(r, y + 0.2), (r + 0.12, y + 0.22), (r + 0.12, y + 0.4), (r, y + 0.42)], 20)
            for turn in (-50, 0, 50, 100):
                with kit.at(turn=turn), kit.at(0.0, 0.0, r):
                    b.pane(kit, -0.42, y + 0.85, 0.42, y + 2.65, 0.035)
                    if i < 4:
                        kit.use("plain", WHITE)
                        for q, s in (((-0.45, y + 0.8), (-0.45, y + 2.7)), ((0.45, y + 0.8), (0.45, y + 2.7)),
                                     ((0.0, y + 0.85), (0.0, y + 2.65)),
                                     ((-0.45, y + 1.95), (0.45, y + 1.95)), ((-0.5, y + 0.8), (0.5, y + 0.8))):
                            lath(kit, q, s, 0.07, 0.0, 0.07)
        y = top + 2.6
        kit.use("concrete", city.STONE)
        kit.turned([(r, y - 0.3), (r + 0.16, y - 0.2), (r + 0.3, y), (r + 0.3, y + 0.12), (r, y + 0.14)], 20)
        kit.use("slates", city.GREEN)
        with kit.light(6.0):
            kit.turned([(r + 0.12, y + 0.12), (r + 0.08, y + 0.7), (r * 0.86, y + 1.5), (r * 0.55, y + 2.2),
                        (r * 0.25, y + 2.55)], 20)
        kit.density = 0.0
        kit.use("plaster", city.STONE)
        kit.turned([(0.55, y + 2.5), (0.5, y + 2.6), (0.5, y + 2.75)], 12)
        kit.use("plain", (0.15, 0.1, 0.7), "lit")
        kit.turned([(0.4, y + 2.7), (0.4, y + 3.6)], 12)
        kit.use("plaster", city.STONE)
        for i in range(6):
            a = i * math.pi / 3
            kit.tube([(math.sin(a) * 0.43, y + 2.7, math.cos(a) * 0.43),
                      (math.sin(a) * 0.43, y + 3.6, math.cos(a) * 0.43)], 0.05, 4)
        kit.use("slates", city.GREEN)
        kit.turned([(0.6, y + 3.58), (0.42, y + 3.95), (0.12, y + 4.3), (0.0, y + 4.9)], 12)
        kit.use("plain", (0.9, 0.72, 0.34))
        with kit.at(0.0, y + 4.95, 0.0):
            kit.turned([(0.0, -0.14), (0.13, 0.0), (0.0, 0.14)], 8)
    backs.chimney(walls, kit, x0 + 0.9, z1 - 5.2, top + 5.0, 1.5, 4)
    backs.chimney(walls, kit, x0 + 0.9, z0 + 4.0, top + 5.0, 1.5, 4)
    backs.chimney(walls, kit, x1 - 2.6, z0 + 4.0, top + 4.8, 1.2, 3)
    with kit.at(x0 + 3.4, top + 3.3, z1 - 9.0):
        things.aerial(kit, 2.6, ((0.0, 7, 1.2), (0.5, 5, 1.5)))


def hotel(walls, kit):
    """A tall old hotel that frames the boulevard on its other side. It is
    higher than the roof with the cage: one sees into its top floors."""
    x0, x1, z0, z1, top = p.HOTEL
    box = (x0, x1, z0, z1)
    look = ("plaster", "own", (0.8, 0.73, 0.63))
    city.shell(walls, kit, box, p.STREET, top, look, "fblr", 0.95, 2.4, ("flags", (0.9, 0.86, 0.8)), 3.0)
    for s in "flr":
        with city.side((kit,), box, s) as half:
            floors = city.rows_of(p.STREET + 4.5, top - 0.7, 3.5)
            bays = max(3, round(2 * half / 2.45))
            gap = (2 * half - 1.2) / bays
            city.panes(kit, half, floors[:6], bays, 1.15, 2.1, 0.7, 2)
            city.panes(kit, half, floors[6:], bays, 1.15, 2.1, 0.7, 1)
            city.cornice(kit, half, top + 0.95, 0.6)
            city.band(kit, half, floors[1] + 0.05, 0.24, 0.16)
            city.band(kit, half, floors[3] + 0.05, 0.2, 0.12)
            city.band(kit, half, p.STREET + 4.4, 0.3, 0.2)
            city.panes(kit, half, [p.STREET], max(2, round(half / 2)), 3.2, 3.2, 0.3, 0)
            # Pediments over the windows one sees best, balconies of iron.
            for i in range(bays):
                x = -half + 0.6 + (i + 0.5) * gap
                for level in (0, 1):
                    y = floors[level] + 2.95
                    kit.use("concrete", city.STONE)
                    lath(kit, (x - 0.75, y), (x + 0.75, y), 0.16, 0.0, 0.14)
                if i % 2 == 0:
                    _iron_balcony(kit, x, floors[2] + 0.55)
            kit.use("plaster", city.STONE)
            for x in (-half + 0.22, half - 0.22):
                lath(kit, (x, floors[5]), (x, top - 0.1), 0.42, 0.0, 0.09)
    # A terrace on top: sunshades, tubs, bulbs.
    for x, z in ((x0 + 2.4, z1 - 2.4), (x0 + 6.9, z1 - 2.6), (x0 + 2.5, z1 - 6.6)):
        with kit.at(x, top, z):
            hall.parasol(kit)
            ashore.table(kit, (WHITE, "own"), chairs=(80, 250), cups=False)
    for x, z in p.HOTEL_TREES:
        with kit.at(x, top, z):
            planter(kit)
    points = [(x0 + 0.6, z1 - 0.6), (x1 - 0.6, z1 - 0.6), (x0 + 0.6, z1 - 9.6), (x1 - 0.6, z1 - 9.6)]
    for x, z in points:
        kit.use("steel", (0.35, 0.37, 0.38))
        kit.tube([(x, top, z), (x, top + 3.3, z)], 0.04, 5)
    for i, j in ((0, 1), (0, 2), (1, 2), (0, 3)):
        q, r = points[i], points[j]
        things.string(kit, (q[0], top + 3.2, q[1]), (r[0], top + 3.2, r[1]), 0.45, 10)
    city.clutter(walls, kit, (x0, x1, z0, z0 + 8.5), top, 12)


def _iron_balcony(kit, x, y, wide=1.7, out=0.62):
    kit.use("concrete", city.STONE)
    kit.box((x - wide / 2, y - 0.14, 0.0), (x + wide / 2, y, out), 0.0, 0)
    kit.use("iron", (0.45, 0.5, 0.48))
    a, c = x - wide / 2 + 0.05, x + wide / 2 - 0.05
    path = [(a, 0.0), (a, out - 0.05), (c, out - 0.05), (c, 0.0)]
    for h in (0.12, 0.92):
        kit.tube([(u, y + h, w) for u, w in path], 0.018, 4, caps=False)
    for u in np.linspace(a, c, 10):
        kit.tube([(u, y + 0.12, out - 0.05), (u, y + 0.92, out - 0.05)], 0.008, 3, caps=False)


def plinth(walls, kit):
    """The house a landmark stands on: its roof lies at zero, so that the game
    can put it at any height. Of brick, with a terrace around the top."""
    h = p.PLINTH_HALF
    box = (-h, h, -h, h)
    low = -30.0
    city.shell(kit, kit, box, low, 0.0, ("plaster", "wall", (1, 1, 1)), "fblr", 0.5, 0.0,
               ("plaster", (0.62, 0.61, 0.6)))
    for s in "fblr":
        with city.side((kit,), box, s) as half:
            floors = city.rows_of(low, -0.3, 3.2)
            city.panes(kit, half, floors, 7, 1.25, 1.8, 0.75, 1)
            city.cornice(kit, half, 0.5)
    w = 0.16
    for q, r in (((-h + w, h - w), (h - w, h - w)), ((h - w, h - w), (h - w, -h + w)),
                 ((h - w, -h + w), (-h + w, -h + w)),
                 ((-h + w, -h + w), (-h + w, h - w))):
        things.rail(kit, q, r, 0.5, 0.6, 2.6, rows=2)


def tub(kit):
    """A large tub of planks for a tree, a little sunk so that its trunk
    comes out of the earth."""
    with kit.at():
        kit.density = 0.0
        for turn in (0, 90, 180, 270):
            with kit.at(turn=turn):
                for i in range(4):
                    kit.use("timber", (0.66, 0.52, 0.38)).shade(0.1)
                    kit.box((-0.68, 0.06 + i * 0.16, 0.64), (0.68, 0.06 + i * 0.16 + 0.15, 0.68), 0.0, 0)
                kit.use("steel", (0.4, 0.42, 0.42))
                kit.box((-0.7, 0.05, 0.66), (-0.62, 0.72, 0.7), 0.0, 1)
                kit.box((0.62, 0.05, 0.66), (0.7, 0.72, 0.7), 0.0, 1)
        kit.use("bark", (0.5, 0.4, 0.3))
        kit.add([(-0.64, 0.64, 0.64), (0.64, 0.64, 0.64), (0.64, 0.64, -0.64), (-0.64, 0.64, -0.64)], [[0, 1, 2, 3]],
                [(0, 0), (1.3, 0), (1.3, 1.3), (0, 1.3)])
