# SPDX-License-Identifier: GPL-2.0-or-later
"""What closes the picture: the blocks of the city down to the river, a bridge
on cables, the hill on the other bank with its small houses, the tower of the
television, and the life in the streets. Imported by rooftop_gathered.py."""
import math

import numpy as np

import buildings as b
import rooftop_city as city
import rooftop_ground as ground
import rooftop_plan as p
import rooftop_things as things

GABLES = [((0.8, 0.75, 0.66), (0.62, 0.42, 0.35)), ((0.76, 0.67, 0.56), (0.58, 0.41, 0.35)),
          ((0.8, 0.79, 0.74), (0.46, 0.45, 0.47)),
          ((0.7, 0.58, 0.49), (0.54, 0.4, 0.34))]


# --- the city -----------------------------------------------------------------------------------------

def ceiling(x, z):
    """How high a house may be at a place, so that the picture stays as it was
    composed: low before the landmark, the bridge and the tower, high at the
    edges; and nothing that takes the evening sun from the roof."""
    if z < -100.0:
        t = x / (20.5 - z)
        if -0.27 < t < 0.1:
            return -15.0 if t > -0.02 else -10.0
        if t < 0.37:
            return -2.0 if t > 0.0 else 5.0
        return 11.0
    if x < -60.0:
        return min(4.0 + (abs(x) - 60.0) * 0.2, 24.0)
    return 7.0


def _seen(x, z):
    """Which walls of a house far away one ever looks at."""
    out = ("f" if z < 0.0 else "b") + ("r" if x < -12.0 else ("l" if x > 12.0 else ""))
    return out if abs(z) > 30.0 or len(out) == 1 else out[1:] + out[0]


def first_ring(walls, kit):
    """The blocks right across the streets, drawn up one by one."""
    salt, rose, sand = ("plaster", "own", city.SALT), ("plaster", "wall", (1, 1, 1)), ("plaster", "wall_2", (1, 1, 1))
    brick, dark = ("brick", "wall", (0.95, 0.92, 0.88)), ("brick", "own", city.BRICKS[1])
    old, slab, deco = city.old, city.slab, city.deco
    # Behind the near row, left of the boulevard; then right of it.
    old(walls, kit, (-31.0, -24.8, -89.0, -59.0), -6.4, sand, "fl", 1)
    city.mansard(kit, (-31.0, -24.8, -89.0, -59.0), -5.6, 2.8, (0.74, 0.5, 0.42), "fr", 1.3)
    old(walls, kit, (-5.2, 5.0, -73.0, -56.0), -6.6, rose, "flr", 1)
    city.clutter(walls, kit, (-5.2, 5.0, -73.0, -56.0), -6.6, 21, True)
    slab(walls, kit, (-5.2, 5.0, -89.0, -75.0), -12.0, salt, "fr", 1, seed=2)
    old(walls, kit, (21.0, 31.0, -72.0, -58.0), -0.6, brick, "flr", 1)
    with kit.at(25.0, 0.2, -68.0):
        things.tank(kit, 1.5, 2.6, 2.2, near=False)
    slab(walls, kit, (21.0, 31.0, -89.5, -74.0), -4.5, salt, "flr", 1, seed=1, rail=((1, 1, 1), "accent"))
    city.clutter(walls, kit, (21.0, 31.0, -89.5, -74.0), -4.5, 23)
    # Across the left street.
    old(walls, kit, (-66.0, -47.0, -56.0, -37.0), -0.4, brick, "fr", 1)
    with kit.at(-50.8, 0.4, -41.0):
        things.tank(kit, 1.7, 3.0, 2.8, near=False)
    city.clutter(walls, kit, (-66.0, -47.0, -56.0, -37.0), -0.4, 31, True)
    slab(walls, kit, (-66.0, -50.0, -89.0, -60.0), 12.5, sand, "fr", 1, seed=0)
    city.clutter(walls, kit, (-66.0, -50.0, -89.0, -60.0), 12.5, 32)
    old(walls, kit, (-66.0, -47.0, -21.0, -2.0), -4.2, rose, "rf", 1)
    city.mansard(kit, (-66.0, -47.0, -21.0, -2.0), -3.4, 3.2, (0.6, 0.62, 0.68), "r", 1.6)
    slab(walls, kit, (-66.0, -47.0, 0.0, 19.0), 1.2, salt, "rf", 1, seed=1)
    city.clutter(walls, kit, (-66.0, -47.0, 0.0, 19.0), 1.2, 33)
    # Across the right street.
    deco(walls, kit, (47.0, 65.0, -89.0, -66.0), 17.0, ("plaster", "own", (0.82, 0.72, 0.6)), "fl", seed=4, frame=1)
    old(walls, kit, (47.0, 66.0, -62.0, -37.0), -2.6, sand, "fl", 1)
    city.clutter(walls, kit, (47.0, 66.0, -62.0, -37.0), -2.6, 41, True)
    with kit.at(50.6, -1.8, -41.5):
        things.tank(kit, 1.5, 2.6, 2.2, near=False)
    slab(walls, kit, (47.0, 66.0, -21.0, 0.0), 4.0, rose, "lf", 1, seed=0)
    city.clutter(walls, kit, (47.0, 66.0, -21.0, 0.0), 4.0, 42)
    old(walls, kit, (47.0, 66.0, 2.0, 19.0), -3.0, dark, "lf", 1)
    city.clutter(walls, kit, (47.0, 66.0, 2.0, 19.0), -3.0, 43, True)
    # Behind the camera.
    for i, (x0, x1, top, kind) in enumerate(((-66.0, -47.0, 4.0, 1), (-31.0, -12.0, -3.0, 0), (-12.0, 9.0, 1.6, 1),
                                             (9.0, 31.0, -5.0, 0),
                                             (47.0, 66.0, 6.0, 0))):
        box = (x0, x1, 35.0, 54.0)
        look = (sand, salt, rose, brick, salt)[i]
        sides = "b" + ("r" if x0 < -40 else ("l" if x0 > 40 else ""))
        if kind:
            slab(walls, kit, box, top, look, sides, 1, seed=i)
        else:
            old(walls, kit, box, top, look, sides, 1)
        city.clutter(walls, kit, box, top, 50 + i, i % 2 == 1)


def town(walls, kit):
    """All the blocks further away."""
    rng = np.random.default_rng(77)
    kit.coarse = walls.coarse = True
    number = 0
    for a, c, e, f in ground.blocks():
        x, z = (a + c) / 2, (e + f) / 2
        if (abs(x) < 70.0 and -100.0 < z < 56.0) or math.hypot(x, z) > 232.0:
            continue
        # A block is two houses, or four where it is long.
        xs = [a, c] if c - a < 24.0 else ([a, x + float(rng.uniform(-3, 3)), c] if c - a < 50.0
                                          else list(np.linspace(a, c, 4)))
        zs = [e, f] if f - e < 30.0 else ([e, z + float(rng.uniform(-3, 3)), f] if f - e < 50.0
                                          else [e, e + 17.0, e + 35.0, f])
        for x0, x1 in zip(xs, xs[1:]):
            for z0, z1 in zip(zs, zs[1:]):
                mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
                far = math.hypot(mx, mz)
                number += 1
                if (far > 150.0 and rng.random() < 0.25) or (mz > 130.0 and abs(mx) > 110.0):
                    continue
                most = ceiling(mx, mz)
                if rng.random() > 0.72:
                    top = most - float(rng.uniform(0.0, 4.0))
                else:
                    top = most - 5.0 - 15.0 * float(rng.uniform(0.0, 1.0)) ** 1.3
                top = min(max(top, -30.0), most)
                city.generic(walls, kit, (x0, x1 - 0.4 * (x1 < c), z0 + 0.4 * (z0 > e), z1), top,
                             number * 3 + int(far), _seen(mx, mz))
    kit.coarse = walls.coarse = False


def ends(walls, kit):
    """Houses across the ends of the streets, so that none runs out into
    nothing."""
    rng = np.random.default_rng(31)
    looks = [("plaster", "own", city.SALT), ("plaster", "wall", (1, 1, 1)), ("concrete", "own", (0.8, 0.77, 0.72)),
             ("plaster", "wall_2", (1, 1, 1))]
    kit.coarse = walls.coarse = True
    spots = [(x, x + 21.5, 222.0, 240.0, "b") for x in np.arange(-150.0, 150.0, 22.0)]
    spots += [(x, x + 18.0, z, z + 23.5, "r" if x < 0 else "l") for x in (-262.0, 244.0)
              for z in np.arange(-226.0, 200.0, 24.0)]
    for i, (x0, x1, z0, z1, which) in enumerate(spots):
        box = (float(x0), float(x1), float(z0), float(z1))
        top = float(rng.uniform(-18.0, 8.0))
        city.shell(walls, kit, box, p.STREET, top, looks[int(rng.integers(4))], which, 0.7)
        with city.side((kit,), box, which) as half:
            city.panes(kit, half, city.rows_of(p.STREET + 3.0, top, 3.3)[:9], 6, 1.5, 1.8, 0.8, keep=0.8)
    kit.coarse = walls.coarse = False


# --- the river and the hill -------------------------------------------------------------------------

def bridge(kit):
    """A bridge on cables over the river, in line with the boulevard: two
    gates that carry fans of steel, lamps along the deck."""
    kit.density = 0.0
    x, half, y = p.BRIDGE_X, 8.0, p.DECK
    near, far = p.RIVER[1] + 42.0, p.RIVER[0] - 34.0
    steps = np.linspace(near, far, 15)

    def deck(z):
        # It rises from the boulevard and comes down on the other bank.
        if z > p.RIVER[1] + 4.0:
            t = (near - z) / (near - p.RIVER[1] - 4.0)
        elif z < p.RIVER[0] - 2.0:
            t = (z - far) / (p.RIVER[0] - 2.0 - far)
        else:
            t = 1.0
        t = min(max(t, 0.0), 1.0)
        return p.STREET + (y - p.STREET) * t * t * (3 - 2 * t)

    kit.use("plain", (0.27, 0.26, 0.27))
    kit.surface([[(x - half, deck(z), z), (x + half, deck(z), z)] for z in steps])
    for s in (-1, 1):
        kit.use("plaster", (0.84, 0.83, 0.8))
        kit.surface([[(x + s * half, deck(z) - 1.3, z) for z in steps],
                     [(x + s * half, deck(z) + 0.9, z) for z in steps]], flip=s < 0)
        kit.surface([[(x + s * half, deck(z) + 0.9, z) for z in steps],
                     [(x + s * (half - 0.4), deck(z) + 0.9, z) for z in steps]], flip=s < 0)
        kit.surface([[(x + s * (half - 0.4), deck(z) + 0.9, z) for z in steps],
                     [(x + s * (half - 0.4), deck(z), z) for z in steps]], flip=s < 0)
    top = 10.5
    for k, z in enumerate(p.PYLONS):
        kit.use("plaster", (0.92, 0.89, 0.83))
        for s in (-1, 1):
            w = 1.3
            low, mid, up = (x + s * (half + 3.0), p.STREET - 1.5), (x + s * (half + 1.6), y), (x + s * 3.6, top)
            rows = []
            for (cx, cy), r in ((low, 1.9), (mid, 1.6), (up, 1.0)):
                rows.append([(cx - r, cy, z + w), (cx + r, cy, z + w), (cx + r, cy, z - w), (cx - r, cy, z - w)])
            kit.surface(rows, closed_u=True)
        for h, w in ((y - 2.6, half + 1.6), (top - 3.0, 4.6), (top - 11.0, 6.4)):
            kit.box((x - w, h, z - 0.9), (x + w, h + 1.6, z + 0.9), 0.0, 0)
        kit.box((x - 4.8, top - 0.5, z - 1.2), (x + 4.8, top + 0.5, z + 1.2), 0.0, 0)
        city.beacon(kit, x - 3.6, top + 0.9, z, 0.4)
        city.beacon(kit, x + 3.6, top + 0.9, z, 0.4)
        kit.use("plain", (0.94, 0.93, 0.9))
        for s in (-1, 1):
            for i in range(8):
                for way in (-1, 1):
                    out = 5.5 + i * (1.75 if way == (1 if k else -1) else 3.3)
                    foot = z + way * out
                    a = (x + s * (4.2 + i * 0.12), top - 1.2 - i * 1.0, z + way * 1.0)
                    c = (x + s * (half - 0.2), deck(foot) + 0.9, foot)
                    kit.tube([a, c], 0.17, 3, caps=False)
    for z in np.arange(near - 6.0, far + 4.0, -11.0):
        for s in (-1, 1):
            kit.use("steel", (0.4, 0.42, 0.44))
            kit.tube([(x + s * (half - 0.3), deck(z) + 0.9, z), (x + s * (half - 0.3), deck(z) + 7.0, z),
                      (x + s * (half - 1.8), deck(z) + 7.4, z)],
                     0.11, 3, caps=False)
            kit.use("plain", (1.0, 0.9, 0.7), "lamp")
            kit.block((x + s * (half - 1.9), deck(z) + 7.25, z), (0.9, 0.24, 0.5), 0.0)
    # Cars on their way over it.
    _traffic(kit, [(x - 4.2, z, deck(z), -1) for z in (-214.0, -231.0, -262.0, -276.0)]
             + [(x + 4.2, z, deck(z), 1) for z in (-222.0, -247.0, -270.0, -301.0)])


def _traffic(kit, cars):
    """Far cars: a body, and the lights one sees of them. `way` 1 drives away
    along negative z."""
    tones = [(0.75, 0.3, 0.26), (0.85, 0.85, 0.82), (0.25, 0.35, 0.5), (0.3, 0.32, 0.33), (0.85, 0.66, 0.25),
             (0.5, 0.56, 0.55)]
    for i, (x, z, y, way) in enumerate(cars):
        kit.use("plain", tones[i % 6])
        kit.box((x - 0.9, y + 0.3, z - 2.1), (x + 0.9, y + 0.95, z + 2.1), 0.0, 2)
        kit.use("plain", (0.12, 0.14, 0.17))
        kit.box((x - 0.78, y + 0.95, z - 1.1), (x + 0.78, y + 1.45, z + 1.3), 0.0, 2)
        for s in (-1, 1):
            for end in (1, -1):
                kit.use("plain", (1.0, 0.14, 0.08) if way * end > 0 else (1.0, 0.95, 0.8), "lamp")
                u, v, w = x + s * 0.6 - 0.2 * end, x + s * 0.6 + 0.2 * end, z + 2.12 * end
                kit.add([(u, y + 0.6, w), (v, y + 0.6, w), (v, y + 0.82, w), (u, y + 0.82, w)], [[0, 1, 2, 3]],
                        [(0, 0), (1, 0), (1, 1), (0, 1)])


def bank(kit):
    """Tall houses along the other bank, with lights in the water's edge."""
    rng = np.random.default_rng(8)
    x = -214.0
    while x < 214.0:
        wide, tall = float(rng.uniform(11.0, 20.0)), float(rng.uniform(9.0, 17.0))
        if x < p.BRIDGE_X + 15.0 and x + wide > p.BRIDGE_X - 15.0:
            x = p.BRIDGE_X + 15.5
            continue
        wall, tile = GABLES[int(rng.integers(4))]
        y, z = p.STREET + 1.2, -313.0
        kit.use("plain", wall).shade(0.08)
        box = (x, x + wide, z - 9.0, z)
        for s in "flr":
            with city.side((kit,), box, s) as half:
                city._flat(kit, -half, y, half, y + tall, 0.0)
        kit.use("plain", tile).shade(0.1)
        low, high = y + tall, y + tall + 3.2
        points = [(x - 0.4, low, z + 0.4), (x + wide + 0.4, low, z + 0.4), (x + wide + 0.4, low, z - 9.4),
                  (x - 0.4, low, z - 9.4),
                  (x + 2.0, high, z - 4.0), (x + wide - 2.0, high, z - 4.0)]
        kit.add(points, [[0, 1, 5, 4], [1, 2, 5], [3, 0, 4]],
                [(0, 0), (1, 0), (1, 1), (0, 1), (0, 0), (1, 0), (1, 1), (0, 0), (1, 0), (1, 1)])
        with kit.at(x + wide / 2, 0.0, z):
            city.panes(kit, wide / 2, city.rows_of(y, low - 0.2, 3.1), round(wide / 2.9), 1.3, 1.7, 0.8, margin=0.6,
                       keep=0.9)
        x += wide + (0.0 if rng.random() < 0.7 else 7.0)


def village(kit):
    """Small houses in rows up the hill, trees between and behind them, and
    the lamps of their lanes."""
    rng = np.random.default_rng(5)
    kit.density = 0.0
    spots = []
    for row, z in enumerate(np.arange(-328.0, -470.0, -8.4)):
        # A row follows the hill in gentle waves, with gaps where gardens are.
        shift = float(rng.uniform(0.0, 50.0))
        for x in np.arange(-300.0, 300.0, 9.2):
            at = float(x) + 4.6 * (row % 2) + float(rng.uniform(-1.4, 1.4))
            way = z + 3.0 * math.sin(at * 0.03 + row)
            full = math.sin((at + shift) * 0.06
                            + row * 1.9) + 0.45 - 0.9 * (-z - 328.0) / 142.0 - 0.5 * (abs(at) / 300.0) ** 2
            if full < float(rng.uniform(-0.3, 0.5)) or math.hypot(at - p.MAST[0], way - p.MAST[1]) < 13.0:
                continue
            if abs(at - p.BRIDGE_X) > 9.0 or z < -350.0:
                spots.append((at, way))
    for x, z in spots:
        y = ground.hill(x, z) - 1.2
        w, d, h = float(rng.uniform(2.5, 4.1)), float(rng.uniform(2.3, 3.2)), float(rng.uniform(4.4, 6.8))
        wall, tile = GABLES[int(rng.integers(4))]
        along = rng.random() < 0.62
        rise = float(rng.uniform(1.9, 2.8))
        kit.use("plain", wall).shade(0.1)
        side = 1 if x < 0 else -1
        square = [(0, 0), (1, 0), (1, 1), (0, 1)]
        kit.add([(x - w, y, z + d), (x + w, y, z + d), (x + w, y + h, z + d), (x - w, y + h, z + d)], [[0, 1, 2, 3]],
                square)
        ring = [(x + side * w, y, z + d), (x + side * w, y, z - d), (x + side * w, y + h, z - d),
                (x + side * w, y + h, z + d)]
        kit.add(ring if side > 0 else ring[::-1], [[0, 1, 2, 3]], square)
        o = 0.3
        if along:
            tip = [(x + side * w, y + h, z + d), (x + side * w, y + h, z - d), (x + side * w, y + h + rise, z)]
            kit.add(tip if side > 0 else tip[::-1], [[0, 1, 2]], [(0, 0), (1, 0), (0.5, 1)])
            kit.use("plain", tile).shade(0.12)
            kit.add([(x - w - o, y + h - 0.2, z + d + o), (x + w + o, y + h - 0.2, z + d + o),
                     (x + w + o, y + h + rise, z), (x - w - o, y + h + rise, z)],
                    [[0, 1, 2, 3]], square)
        else:
            kit.add([(x - w, y + h, z + d), (x + w, y + h, z + d), (x, y + h + rise, z + d)], [[0, 1, 2]],
                    [(0, 0), (1, 0), (0.5, 1)])
            kit.use("plain", tile).shade(0.12)
            for s in (-1, 1):
                ring = [(x + s * (w + o), y + h - 0.2, z + d + o), (x + s * (w + o), y + h - 0.2, z - d),
                        (x, y + h + rise, z - d), (x, y + h + rise, z + d + o)]
                kit.add(ring if s > 0 else ring[::-1], [[0, 1, 2, 3]], square)
        for i in range(int(rng.integers(1, 4))):
            wx = x + w * (-0.6 + 0.6 * i)
            wy = y + h * (0.64 if rng.random() < 0.6 else 0.32)
            b.pane(kit, wx - 0.45, wy, wx + 0.45, wy + 1.2, z + d + 0.06)
    # Trees in clumps: each a few round crowns, darker below.
    count = 0
    while count < 300:
        x, z = float(rng.uniform(-330, 330)), -316.0 - 165.0 * float(rng.uniform(0.0, 1.0)) ** 0.8
        count += 1
        if any(abs(x - q[0]) < 5.6 and abs(z - q[1]) < 4.0 for q in spots):
            continue
        tone = [(0.42, 0.54, 0.36), (0.5, 0.58, 0.38), (0.36, 0.5, 0.38)][count % 3]
        for _ in range(int(rng.integers(2, 5))):
            r = float(rng.uniform(1.5, 3.0))
            u, v = x + float(rng.normal(0, 2.4)), z + float(rng.normal(0, 1.4))
            kit.use("moss", tone).shade(0.2)
            with kit.at(u, ground.hill(u, v) + r * 0.9, v, turn=float(rng.uniform(0, 60)),
                        tilt=float(rng.uniform(-10, 10))):
                kit.turned([(r * 0.55, -r), (r, -0.15 * r), (r * 0.72, r * 0.7), (0.0, r * 1.1)], 7)
    # Lamps along the lanes.
    for row, z in enumerate(np.arange(-322.0, -440.0, -16.8)):
        for x in np.arange(-220.0, 220.0, 27.0):
            at = float(x) + 11.0 * (row % 2) + float(rng.uniform(-4, 4))
            far = z + 3.0 * math.sin(at * 0.03 + row)
            y = ground.hill(at, far) + 5.0
            kit.use("plain", (1.0, 0.86, 0.6), "lamp")
            kit.add([(at - 0.3, y, far), (at + 0.3, y, far), (at + 0.3, y + 0.5, far), (at - 0.3, y + 0.5, far)],
                    [[0, 1, 2, 3]], square)


def mast(kit):
    """The tower of the television on top of the hill: a shaft of concrete, a
    basket with a round of windows, a needle in red and white."""
    kit.density = 0.0
    x, z = p.MAST
    y = ground.hill(x, z) - 2.0
    with kit.at(x, y, z):
        kit.use("plaster", (0.88, 0.87, 0.84))
        kit.turned([(6.4, 0.0), (4.4, 9.0), (3.3, 24.0), (2.7, 46.0), (2.5, 62.0)], 14)
        for h, r in ((8.6, 4.9), (23.6, 3.7), (38.0, 3.3), (52.0, 3.0)):
            kit.turned([(r - 0.5, h - 0.5), (r, h), (r, h + 0.7), (r - 0.5, h + 1.0)], 14)
        for h in (14.0, 19.0, 28.0, 33.0, 42.0, 47.0):
            kit.use("plain", (0.2, 0.3, 0.3), "lit")
            city._flat(kit, -0.45, h, 0.45, h + 1.5, 3.95 - h * 0.022)
        kit.use("plaster", (0.9, 0.89, 0.86))
        kit.turned([(2.5, 61.0), (6.5, 66.0), (8.2, 67.5), (8.2, 69.5)], 18)
        kit.use("plain", (0.1, 0.0, 0.25), "lit")
        kit.turned([(7.8, 69.5), (7.5, 72.5)], 18)
        kit.use("plaster", (0.9, 0.89, 0.86))
        kit.turned([(8.6, 72.5), (8.6, 74.0), (6.0, 75.6), (3.0, 76.4)], 18)
        kit.turned([(3.4, 76.0), (3.4, 81.0), (1.6, 82.5)], 12)
        for i in range(6):
            kit.use("plain", (0.78, 0.24, 0.2) if i % 2 == 0 else (0.92, 0.91, 0.88))
            kit.turned([(1.2 - i * 0.16, 82.0 + i * 6.0), (1.04 - i * 0.16, 88.0 + i * 6.0)], 8)
        for h, r in ((118.5, 0.5), (100.0, 0.0), (75.2, 0.0)):
            for a in ((0.0,) if r else (0.4, 2.5, 4.6)):
                d = 0.0 if r else (1.3 if h > 90 else 8.7)
                city.beacon(kit, math.sin(a) * d, h, math.cos(a) * d, 0.55)


# --- down in the streets --------------------------------------------------------------------------------

def lamps_below():
    """Where the lamps of the streets stand that one can look down on: x, z."""
    out = [(x, z) for z in (-35.4, -22.9) for x in (-27.0, -13.5, 0.0, 25.0)]
    out += [(x, -25.2) for x in (13.0,)]
    out += [(s * x, z) for s in (-1, 1) for x in (32.9, 45.3) for z in (-52.0, -14.0, 2.0, 16.0, 44.0)]
    out += [(x, z) for x in (p.BOULEVARD[0] + 1.6, p.BOULEVARD[1] - 1.6)
            for z in (-44.0, -58.0, -72.0, -86.0, -108.0, -124.0, -142.0, -160.0, -178.0)]
    out += [(x, 20.9) for x in (-20.0, 0.0, 20.0)] + [(x, 33.3) for x in (-24.0, -6.0, 12.0, 28.0)]
    return out


def street_life(kit):
    """Lamps on arms and the evening's traffic."""
    kit.density = 0.0
    y = p.PAVEMENT
    for x, z in lamps_below():
        kit.use("steel", (0.36, 0.38, 0.4))
        kit.tube([(x, y, z), (x, y + 6.6, z)], 0.07, 3, caps=False)
        kit.use("plain", (1.0, 0.92, 0.74), "lamp")
        with kit.at(x, y + 6.8, z):
            kit.turned([(0.0, -0.3), (0.34, 0.0), (0.0, 0.3)], 6)
    # Further out only their light is there.
    far = [(s * x, z) for s in (-1, 1) for x in np.arange(56.0, 236.0, 20.0) for z in (-35.2, -22.9, 20.9, 33.3)]
    far += [(s * x, z) for s in (-1, 1) for x in (32.9, 45.3)
            for z in (-72.0, -96.0, -122.0, -148.0, -176.0, 62.0, 84.0, 106.0, 130.0, 156.0)]
    for x, z in far:
        kit.use("plain", (1.0, 0.9, 0.7), "lamp")
        with kit.at(x, y + 6.8, z):
            kit.turned([(0.0, -0.34), (0.38, 0.0), (0.0, 0.34)], 4)
    b0, b1 = p.BOULEVARD
    cars = [(b0 + 4.4, z, p.STREET, -1) for z in (-50.0, -63.0, -81.0, -112.0, -119.0, -139.0, -158.0, -176.0)]
    cars += [(b1 - 4.4, z, p.STREET, 1) for z in (-46.0, -70.0, -78.0, -116.0, -133.0, -149.0, -167.0, -185.0)]
    cars += [(s * 39.0 + o, z, p.STREET, 1 if o > 0 else -1) for s in (-1, 1)
             for o, z in ((-2.6, -60.0), (2.6, -40.0), (-2.6, -8.0), (2.6, 9.0), (2.6, 30.0), (-2.6, 44.0),
                          (2.6, 70.0), (-2.6, 92.0),
                          (-2.6, -88.0), (2.6, -112.0), (2.6, -131.0), (-2.6, 121.0))]
    _traffic(kit, cars)
    # Along the far and the near street they drive across.
    with kit.at(turn=-90):
        across = []
        for mid, xs in ((-29.0, (-150, -118, -92, -71, -52, -20, 6, 44, 62, 88, 109, 140, 171)),
                        (27.0, (-140, -104, -78, -60, -24, 2, 24, 52, 69, 84, 117, 135, 166))):
            for i, x in enumerate(xs):
                way = 1 if i % 2 == 0 else -1
                # Turned like this, x of the world is -z in here and z is x.
                across.append((mid + 2.8 * way, -float(x), p.STREET, way))
        _traffic(kit, across)
