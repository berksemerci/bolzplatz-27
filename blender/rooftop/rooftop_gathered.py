# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the roof and its city together: which thing stands where. Imported by
build.py."""
import bpy
import numpy as np

import backs
import buildings as b
import cargo
import junk
import rooftop_city as city
import rooftop_far as far
import rooftop_ground as ground
import rooftop_life as life
import rooftop_near as near
import rooftop_plan as p
import rooftop_things as things
from kit import Kit


def lamps():
    """Where light comes from at night: a place and how strong."""
    out = [((x, 3.0, z), 0.8) for x, z in p.POSTS]
    # Over the door of the hut, and the bulbs over the deck.
    out.append(((p.HUT[0] + 0.85, 2.0, p.HUT[1] + 0.5), 0.35))
    x0, x1 = p.DECK_X
    for t in (0.16, 0.5, 0.84):
        for z in (p.DECK_Z[0] + 1.0, p.DECK_Z[1] - 1.0):
            out.append(((x0 + (x1 - x0) * t, 2.25, z), 0.16))
    # The garden, the terrace of the hotel, what falls out of the studio.
    x0, x1, z0, z1, top = p.GARDEN
    out += [((x0 + x, top + 2.5, z1 - z), 0.45) for x, z in ((3.5, 2.5), (9.6, 2.0), (9.6, 7.4), (3.5, 12.5),
                                                             (9.5, 14.0))]
    x0, x1, z0, z1, top = p.HOTEL
    out += [((x0 + x, top + 2.9, z1 - z), 0.45) for x, z in ((2.5, 2.5), (7.3, 3.0), (4.0, 7.5))]
    x0, x1, z0, z1, top = p.ATELIER
    out += [((x0 + x, top + 2.6, z1 - 0.9 - 4.6 * i), 0.4) for i in range(3) for x in (3.5, 9.5)]
    # Lamps in the streets, and what all the windows together throw on the
    # roofs and the fronts.
    out += [((x, p.PAVEMENT + 6.4, z), 2.2) for x, z in far.lamps_below() if z > -130.0]
    for x, y, z, strong in ((-24.0, 8.0, -33.0, 0.5), (-10.0, 7.0, -33.0, 0.5), (1.0, 9.0, -33.0, 0.6),
                            (26.0, 14.0, -33.0, 0.7),
                            (13.0, 6.0, -62.0, 0.9), (13.0, 6.0, -82.0, 0.9), (-42.0, 12.0, -52.0, 0.8),
                            (-43.0, 18.0, -74.0, 0.9),
                            (42.0, 9.0, -48.0, 0.8), (42.0, 22.0, -77.0, 1.0), (56.0, 20.0, -62.0, 0.8),
                            (-42.0, 8.0, -12.0, 0.7),
                            (-42.0, 10.0, 9.0, 0.7), (42.0, 11.0, -10.0, 0.8), (42.0, 8.0, 10.0, 0.7),
                            (-20.0, 7.0, 29.0, 0.7),
                            (0.0, 10.0, 29.0, 0.7), (20.0, 6.0, 29.0, 0.7), (-27.0, 6.0, -74.0, 0.6),
                            (-58.0, 12.0, -36.0, 0.7),
                            (0.0, 4.0, -64.0, 0.5), (-15.0, 6.0, -66.0, 0.6)):
        out.append(((x, y, z), strong))
    return out


def _own_walls(kit):
    """The tower under the roof: its four fronts down to the street."""
    box = (-p.ROOF_X, p.ROOF_X, p.ROOF_FAR, p.ROOF_NEAR)
    for s in "fblr":
        with city.side((kit,), box, s) as half:
            city.slab_wall(kit, half, p.STREET, -0.7, ("plaster", "wall", (1, 1, 1)), 0.0,
                           [p.STREET, -30.0, -12.0, -0.7])
            floors = city.rows_of(p.STREET + 3.6, -0.9, 2.95)
            bays = round(2 * half / 3.4)
            gap = (2 * half - 1.2) / bays
            for i in range(bays):
                x = -half + 0.6 + (i + 0.5) * gap
                for level, y in enumerate(floors):
                    if i % 4 == 2:
                        b.pane(kit, x - 1.1, y + 0.15, x + 1.1, y + 2.35, 0.02)
                        if level < 4:
                            city.balcony(kit, x - 1.45, x + 1.45, y + 0.05, 1.1, (1, 1, 1),
                                         "accent" if i % 8 == 2 else "wall_2")
                    else:
                        b.pane(kit, x - 0.9, y + 0.95, x + 0.9, y + 2.3, 0.02)
                        if level < 5:
                            kit.use("plain", (0.9, 0.9, 0.87))
                            city._flat(kit, x + 0.2, y + 0.95, x + 0.28, y + 2.3, 0.03)
                            city._flat(kit, x - 1.0, y + 0.82, x + 1.0, y + 0.95, 0.032)
            for y in floors:
                kit.use("plaster", (0.78, 0.77, 0.74))
                city._flat(kit, -half, y - 0.12, half, y + 0.06, 0.012)
            city.panes(kit, half, [p.STREET], round(half / 2.2), 3.3, 2.6, 0.4, 0)


def _machines(walls, kit):
    """What keeps the house going, around the cage."""
    def put(x, z, make, *args, turn=0.0, y=0.0, **more):
        with kit.at(x, y, z, turn=turn):
            make(kit, *args, **more)

    things.upstand(kit)
    with kit.at(p.HUT[0], 0.0, p.HUT[1]):
        things.hut(kit)
    with kit.at(*(p.TANK[0], 0.0, p.TANK[1])):
        things.tank(kit)
    for x, z in p.POSTS:
        put(x, z, things.lamp_post)
    # Behind the far fence, from left to right.
    put(-27.4, -17.2, things.plant, turn=90)
    things.duct(kit, [(-27.4, 0.75, -15.6), (-27.4, 0.75, -13.9), (-29.4, 0.75, -13.9)], 0.62)
    things.duct(kit, [(-29.4, 0.9, -13.9), (-29.4, -0.2, -13.9)], 0.62)
    put(-23.4, -19.8, things.condenser, pipe=0.5)
    put(-22.2, -19.8, things.condenser, pipe=0.5)
    put(-24.6, -19.2, things.cowl, 0.22, 1.15)
    for x in (-5.3, -0.3, 4.7):
        put(x, -18.9, things.skylight)
    backs.chimney(walls, kit, -2.8, -20.35, 2.15, 1.3, 4)
    things.pipes(kit, [(-7.6, 0.2, -20.2), (-3.9, 0.2, -20.2)], 3)
    things.pipes(kit, [(-1.8, 0.2, -20.2), (12.4, 0.2, -20.2), (12.4, 0.2, -19.1), (12.4, -0.1, -18.95)], 3)
    put(8.6, -18.7, things.fan, 0.55, 1.0)
    put(10.4, -18.9, things.fan, 0.62, 1.12)
    put(14.0, -19.9, things.condenser, two=True, pipe=0.4)
    put(15.2, -19.9, things.condenser, two=True, pipe=0.4)
    with kit.at(-2.8, 1.5, -20.0):
        things.aerial(kit, 2.6, ((0.0, 7, 1.1), (0.45, 5, 1.4)))
    put(23.2, -19.7, things.cowl, 0.26, 1.25)
    put(22.6, -18.0, things.dome)
    put(30.0, -19.9, things.dish, 0.5, turn=-35)
    # At the left end.
    put(-28.9, -13.0 + 1.2, things.cowl, 0.2, 0.95)
    put(-29.6, -4.9, things.condenser, turn=90)
    put(-29.6, -3.7, things.condenser, turn=90)
    put(-28.2, -1.0, things.fan, 0.5, 0.95)
    put(-29.4, 11.4, things.dome, 0.6)
    put(-29.3, 9.6, things.dome, 0.6)
    things.pipes(kit, [(-30.2, 0.2, -6.6), (-30.2, 0.2, 13.6), (-28.6, 0.2, 13.6), (-28.45, -0.1, 13.6)], 2)
    # At the right end: panels for the sun, and the large machine.
    for z in (12.4, 8.4, 5.7, 3.0):
        put(27.9, z, things.panels)
    things.pipes(kit, [(24.95, 0.16, 12.2), (24.95, 0.16, -3.6), (26.2, 0.16, -3.6)], 2, r=0.025)
    put(28.2, -5.4, things.plant, turn=-90)
    things.duct(kit, [(28.2, 0.8, -7.0), (28.2, 0.8, -10.2), (30.0, 0.8, -10.2)], 0.66)
    things.duct(kit, [(30.0, 1.0, -10.2), (30.0, -0.2, -10.2)], 0.66)
    put(26.0, -8.8, things.fan, 0.5, 0.95)
    put(29.4, -13.2, things.cowl, 0.24, 1.2)
    # Behind the camera, all of it low.
    for x, long in ((-13.5, 3.2), (-1.5, 2.8)):
        put(x, 17.2, things.skylight, long)
    for x in (-20.6, -18.8, 6.4):
        put(x, 17.1, things.dome, 0.55)
    things.pipes(kit, [(-23.0, 0.2, 18.3), (-6.0, 0.2, 18.3)], 3)
    put(3.2, 17.9, things.condenser, turn=180)
    put(4.4, 17.9, things.condenser, turn=180)
    put(19.6, 17.5, things.fan, 0.5, 0.9)
    put(21.4, 17.4, things.fan, 0.5, 0.9)
    put(25.6, 17.6, things.cowl, 0.22, 1.1)


def _people(kit):
    """What was carried up the stairs."""
    life.corner(kit)
    with kit.at(p.LOFT[0], 0.0, p.LOFT[1], turn=90):
        life.loft(kit)
    life.line(kit)
    with kit.at(11.4, 0.0, 16.8):
        life.pool(kit)
    for x, z, turn in ((13.7, 16.9, 172), (15.0, 17.1, 196)):
        with kit.at(x, 0.0, z, turn=turn):
            life.deck_chair(kit)
    for x, z, high in ((16.2, 17.9, 0.36), (16.7, 17.6, 0.28), (9.4, 18.2, 0.34), (21.9, -17.1, 0.4),
                       (21.8, -18.0, 0.32), (15.9, -17.1, 0.4)):
        with kit.at(x, 0.0, z):
            life.potted(kit, high)
    with kit.at(-9.0, 0.0, 17.9):
        life.herbs(kit, 2.4)
    with kit.at(-26.2, 0.0, -11.3, turn=70):
        cargo.sack(kit, 0.9)
    with kit.at(21.25, 0.0, -17.7, turn=90), kit.at(tilt=-9):
        junk.bicycle(kit, (0.62, 0.3, 0.26))
    for x, z in ((8.9, 14.9), (-22.4, -15.4), (24.9, 7.0)):
        with kit.at(x, p.SLABS, z):
            cargo.bin_(kit)


def build():
    """All kits with the set of materials each uses."""
    paving, roof, own = Kit("Paving", seed=3), Kit("Roof", seed=5), Kit("People", seed=7)
    ground.ground(paving, roof)
    walls, streets = Kit("CityWalls", seed=11), Kit("StreetWalls", seed=13)
    _machines(walls, roof)
    _people(own)
    front, town, out = Kit("Near", seed=17), Kit("Town", seed=19), Kit("Far", seed=23)
    front.asleep, town.asleep, out.asleep = 0.42, 0.48, 0.3
    _own_walls(front)
    for make in (near.atelier, near.garden, near.mansion, near.hotel):
        make(walls, front)
    far.first_ring(walls, town)
    far.town(walls, town)
    far.ends(walls, town)
    ground.streets(streets, out)
    ground.slope(out)
    far.bridge(out)
    far.bank(out)
    far.village(out)
    far.mast(out)
    far.street_life(out)
    for kit in (paving, streets, walls, roof, own, front, town, out):
        print("%-10s %7d" % (kit.name, kit.triangles()))
    return [(paving, "ground"), (streets, "ground"), (walls, "ground"), (roof, "things"), (own, "things"),
            (front, "things"),
            (town, "things"), (out, "things")]


def extras():
    """What the game puts up where a ground wants it."""
    house, tub = Kit("Plinth", seed=31), Kit("Tub", seed=33)
    house.asleep = 0.42
    near.plinth(house, house)
    near.tub(tub)
    return [house, tub]


## No house here is high enough to shade the pitch in the evening, so all of
## them throw their shadows.
TALL = ()


def stand_ins():
    """What throws light without being part of the place: the pitch."""
    mesh = bpy.data.meshes.new("pitch")
    x, z = p.CAGE_X, p.CAGE_Z
    mesh.from_pydata([(-x, -z, 0.0), (x, -z, 0.0), (x, z, 0.0), (-x, z, 0.0)], [], [(0, 1, 2, 3)])
    layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
    layer.data.foreach_set("color", [0.1, 0.22, 0.13, 1.0])
    thing = bpy.data.objects.new("pitch", mesh)
    bpy.context.scene.collection.objects.link(thing)
    return [thing]


def tufts():
    """What the wind has sown in the pebbles and beside the slabs, for the
    game: x and z in centimetres, a turn in degrees, a size and a tone in
    percent."""
    rng = np.random.default_rng(141)
    found = {"Grass": [], "Tall": [], "Weed": [], "Dandelion": [], "Daisy": []}

    def put(kind, x, z, low=40, high=80):
        found[kind].append([round(x * 100), round(z * 100), int(rng.integers(0, 360)), int(rng.integers(low, high)),
                            int(rng.integers(0, 100))])

    a, e, f = p.ROOF_X - p.THICK, p.ROOF_FAR + p.THICK, p.ROOF_NEAR - p.THICK
    for i in range(260):
        # In clumps, as seeds fall.
        t, out = float(rng.uniform(0.0, 1.0)), float(rng.uniform(0.08, 0.9)) ** 1.5
        if i % 3 == 0:
            x, z = -a + 2 * a * t, e + out
        elif i % 3 == 1:
            x, z = -a + 2 * a * t, f - out
        else:
            x, z = (1 if rng.random() < 0.5 else -1) * (a - out), e + (f - e) * t
        for _ in range(int(rng.integers(1, 4))):
            put("Grass", x + float(rng.normal(0, 0.12)), z + float(rng.normal(0, 0.05)))
        if i % 6 == 0:
            put("Weed", x, z, 45, 85)
        if i % 13 == 0:
            put("Dandelion", x, z, 50, 85)
        if i % 17 == 0:
            put("Daisy", x, z, 50, 85)
        if i % 9 == 0:
            put("Tall", x, z, 40, 75)
    for _ in range(70):
        s = 1 if rng.random() < 0.5 else -1
        x, z = (float(rng.uniform(-24.0, 24.0)), s * (p.CAGE_Z + p.WALK + 0.05)) if rng.random() < 0.6 else \
            (s * (p.CAGE_X + p.WALK + 0.05), float(rng.uniform(-14.0, 14.0)))
        put("Grass", x, z, 30, 60)
    return found
