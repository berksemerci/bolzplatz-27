# SPDX-License-Identifier: GPL-2.0-or-later
"""The houses of the city as one sees them from a roof: walls, rows of
windows, balconies, tops with all that stands on them. Near ones have frames
in their windows, far ones only what shines. Imported by
rooftop_gathered.py."""
import math
from contextlib import contextmanager

import numpy as np

import backs
import buildings as b
import rooftop_plan as p
import rooftop_things as things
from market_houses import _flat

STONE, SALT = (0.86, 0.82, 0.74), (0.9, 0.87, 0.8)
BRICKS = [(0.95, 0.85, 0.78), (0.8, 0.74, 0.7), (1.0, 0.9, 0.74)]
ROOF = (0.5, 0.5, 0.53)
GREEN = (0.45, 0.66, 0.58)


@contextmanager
def side(kits, box, which):
    """Moves to one wall of a box x0, x1, z0, z1: "f" looks at the camera,
    "b" away from it, "l" and "r" to the sides. Inside, x runs along the wall
    from its middle and z out of it; gives half its length."""
    x0, x1, z0, z1 = box
    mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
    x, z, turn, half = {"f": (mx, z1, 0, (x1 - x0) / 2), "b": (mx, z0, 180, (x1 - x0) / 2),
                        "r": (x1, mz, 90, (z1 - z0) / 2), "l": (x0, mz, -90, (z1 - z0) / 2)}[which]
    before = [k.matrix for k in kits]
    for k in kits:
        with k.at(x, 0.0, z, turn=turn):
            inner = k.matrix
        k.matrix = inner
    yield half
    for k, m in zip(kits, before):
        k.matrix = m


def slab_wall(kit, half, low, high, look, density=0.0, cuts=None):
    """A wall without openings, looking along z. It carries its light in rows
    of corners, so that it gets darker towards the street."""
    layer, by, paint = look
    kit.use(layer, paint, by)
    rows = cuts or ([low, low + (high - low) * 0.45, high - 3.5, high] if high - low > 14 else [low, high])
    points = [(x, y, 0.0) for y in rows for x in (-half, half)]
    faces = [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(len(rows) - 1)]
    flat = [(points[k][0], points[k][1]) for f in faces for k in f]
    with kit.light(density):
        kit.add(points, faces, flat, [(x + half, y - low) for x, y in flat], [0] * len(faces), [(2 * half, high - low)])


def shell(walls, kit, box, low, top, look, sides="fblr", rim=0.8, density=0.0, floor=("plaster", ROOF), lay=0.0):
    """Walls, a low parapet and the flat roof inside it. Brick goes to
    `walls`."""
    wall = walls if look[0] in ("brick", "clinker") else kit
    for s in "fblr":
        with side((wall,), box, s) as half:
            if s in sides:
                slab_wall(wall, half, low, top + rim, look, density)
            else:
                slab_wall(wall, half, top - 4.0, top + rim, look)
    x0, x1, z0, z1 = box
    t = 0.3
    a, c, e, f = x0 + t, x1 - t, z0 + t, z1 - t
    kit.density = 0.0
    kit.use("concrete", STONE)
    y = top + rim
    points = [(x0, y, z1), (x1, y, z1), (x1, y, z0), (x0, y, z0), (a, y, f), (c, y, f), (c, y, e), (a, y, e),
              (a, top, f), (c, top, f), (c, top, e), (a, top, e)]
    faces = [[i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i] for i in range(4)] + [[4 + i, 4 + (i + 1) % 4, 8 + (i + 1) % 4,
                                                                             8 + i] for i in range(4)]
    kit.add(points, faces, [(points[i][0], points[i][2]) for q in faces for i in q])
    ground = walls if floor[0] in ("felt", "ballast", "flags", "lawn") else kit
    ground.use(floor[0], floor[1])
    ring = [(a, top, f), (c, top, f), (c, top, e), (a, top, e)]
    flat = [(x - a, f - z) for x, _, z in ring]
    with ground.light(lay):
        ground.add(ring, [[0, 1, 2, 3]], flat, flat, [0], [(c - a, f - e)])


def rows_of(low, top, storey):
    """Floors from the top down, as their heights."""
    return [top - storey * (i + 1) for i in range(int((top - low) / storey))]


def panes(kit, half, floors, bays, wide, high, sill=0.95, frame=0, keep=1.0, margin=0.6, z=0.02, sills=None):
    """Rows of windows. `frame` 2: with frame, bars and sill, 1: with a sill
    and a bar, 0: glass alone; `keep`: how many of them there are."""
    gap = (2 * half - 2 * margin) / bays
    for level, y in enumerate(floors):
        for i in range(bays):
            if keep < 1.0 and kit.between(0.0, 1.0) > keep:
                continue
            x = -half + margin + (i + 0.5) * gap
            if frame == 2:
                backs._far_window(kit, x, y + sill, wide, high)
                continue
            b.pane(kit, x - wide / 2, y + sill, x + wide / 2, y + sill + high, z)
            if frame == 1:
                kit.use("plain", sills or (0.9, 0.88, 0.82))
                _flat(kit, x - wide / 2 - 0.08, y + sill - 0.14, x + wide / 2 + 0.08, y + sill, z + 0.012)
                _flat(kit, x - 0.035, y + sill, x + 0.035, y + sill + high, z + 0.01)


def band(kit, half, y, high=0.28, out=0.14, tone=STONE, layer="concrete", by="own"):
    """A ledge along a wall: its face, its top and the shade below it."""
    kit.use(layer, tone, by)
    rows = [(y, 0.0), (y, out), (y + high, out), (y + high, 0.0)]
    kit.add([(x, h, z) for h, z in rows for x in (-half - out, half + out)],
            [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(3)],
            [(x, h + z) for i in range(3) for h, z, x in ((*rows[i], -half), (*rows[i], half), (*rows[i + 1], half),
                                                          (*rows[i + 1], -half))])


def balcony(kit, x0, x1, y, out=1.15, tone=(0.9, 0.9, 0.87), by="own"):
    """A floor with a solid front; what is behind it lies in its shade. Far
    away only what one sees from a roof is there."""
    low, high = y - 0.14, y + 0.95
    parts = [([(x0, low, out), (x1, low, out), (x1, high, out), (x0, high, out)], True),
             ([(x1, low, out), (x1, low, 0.0), (x1, high, 0.0), (x1, high, out)], True),
             ([(x0, low, 0.0), (x0, low, out), (x0, high, out), (x0, high, 0.0)], True),
             ([(x0, y, out - 0.05), (x1, y, out - 0.05), (x1, y, 0.0), (x0, y, 0.0)], False),
             ([(x0, low, 0.0), (x1, low, 0.0), (x1, low, out), (x0, low, out)], False),
             ([(x1, y, out - 0.05), (x0, y, out - 0.05), (x0, high, out - 0.05), (x1, high, out - 0.05)], False)]
    for i, (ring, painted) in enumerate(parts[:3] if kit.coarse else parts):
        kit.use("plaster", *((tone, by) if painted else ((0.8, 0.79, 0.76),)))
        kit.add(ring, [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])


def cornice(kit, half, y, deep=0.45):
    """What an old house ends with at the top."""
    band(kit, half, y - 0.9, 0.16, 0.1)
    band(kit, half, y - 0.3, 0.22, deep * 0.6)
    band(kit, half, y - 0.08, 0.22, deep)


# --- kinds of houses ------------------------------------------------------------------------------

def old(walls, kit, box, top, look, sides="flr", frame=0, low=p.STREET, density=0.0, shops=True, storey=3.3, rim=0.8,
        full=True):
    """A town house of a hundred years: tall windows, ledges, a cornice."""
    shell(walls, kit, box, low, top, look, sides, rim, density)
    for s in sides:
        with side((kit,), box, s) as half:
            floors = rows_of(low + 4.0, top - 0.3, storey)
            if not full:
                floors = floors[:6]
            bays = max(2, round(2 * half / 2.5))
            panes(kit, half, floors, bays, 1.15, 1.9, 0.75, frame if s in "fl" else min(frame, 1),
                  1.0 if full else 0.75)
            cornice(kit, half, top + rim)
            band(kit, half, floors[min(1, len(floors) - 1)] + 0.1, 0.18, 0.1)
            if full:
                band(kit, half, low + 4.1, 0.3, 0.16)
                if shops:
                    panes(kit, half, [low], max(2, round(half / 2.2)), 2.9, 2.5, 0.5, 0, margin=0.3)


def slab(walls, kit, box, top, look, sides="flr", frame=0, low=p.STREET, seed=0, storey=2.9, full=True, rail=None):
    """A block of flats of the sixties with columns of balconies."""
    shell(walls, kit, box, low, top, look, sides, 0.6)
    for s in sides:
        with side((kit,), box, s) as half:
            floors = rows_of(low + 3.0, top - 0.1, storey)
            if not full:
                floors = floors[:7]
            bays = max(2, round(2 * half / 3.2))
            gap = (2 * half - 1.0) / bays
            for i in range(bays):
                x = -half + 0.5 + (i + 0.5) * gap
                open_ = (i + seed) % 3 == 1 and 2 * half > 8.0
                for y in floors:
                    if not full and kit.between(0, 1) > 0.8:
                        continue
                    if open_:
                        b.pane(kit, x - gap * 0.34, y + 0.15, x + gap * 0.34, y + 2.35, 0.02)
                        balcony(kit, x - gap * 0.44, x + gap * 0.44, y + 0.05, 1.2,
                                *(rail or ((0.9, 0.9, 0.87), "own")))
                    else:
                        b.pane(kit, x - 0.85, y + 0.95, x + 0.85, y + 2.3, 0.02)
                        if frame:
                            kit.use("plain", (0.9, 0.9, 0.87))
                            _flat(kit, x + 0.2, y + 0.95, x + 0.28, y + 2.3, 0.03)
                            _flat(kit, x - 0.95, y + 0.82, x + 0.95, y + 0.95, 0.032)
            if full and frame:
                for y in floors[::1]:
                    kit.use("plaster", (0.8, 0.79, 0.77))
                    _flat(kit, -half, y - 0.13, half, y + 0.05, 0.012)


def office(walls, kit, box, top, sides="flr", low=p.STREET, seed=0, storey=3.6, tone=(0.5, 0.56, 0.6), full=True,
           piece=2.6):
    """A tower of glass in bands: some floors are still at work."""
    shell(walls, kit, box, low, top, ("sheet", "own", tone), sides, 1.0)
    rng = np.random.default_rng(seed)
    for s in sides:
        with side((kit,), box, s) as half:
            floors = rows_of(low + 4.5, top, storey)
            if not full:
                floors = floors[:8]
            count = max(2, round(2 * half / piece))
            gap = (2 * half - 0.5) / count
            for y in floors:
                busy = rng.random() < 0.55
                i = 0
                while i < count:
                    run = int(rng.integers(1, 4))
                    run = min(run, count - i)
                    x0 = -half + 0.25 + i * gap
                    # Rows of rooms that are lit together are one large pane.
                    if rng.random() < (0.72 if busy else 0.2):
                        kit.use("plain", (rng.uniform(0.1, 0.9), rng.uniform(0.0, 0.5), rng.uniform(0.0, 0.55)), "lit")
                    else:
                        kit.use("plain", (0.3, 0, 0), "glass")
                    _flat(kit, x0, y + 0.75, x0 + run * gap, y + storey - 0.25, 0.02)
                    i += run
            kit.use("sheet", tuple(min(1.0, k * 1.35) for k in tone))
            bottom = floors[-1] + 0.5
            for i in range(count + 1):
                x = -half + 0.25 + i * gap
                _flat(kit, x - 0.06, bottom, x + 0.06, top + 0.2, 0.05)


def deco(walls, kit, box, top, look, sides="flr", low=p.STREET, seed=0, frame=0):
    """A tower that narrows in steps, with piers that run up to a lantern."""
    x0, x1, z0, z1 = box
    tall = top - low
    steps = [(0.0, low, low + tall * 0.62), (0.13, low + tall * 0.62, low + tall * 0.84),
             (0.25, low + tall * 0.84, top)]
    for level, (inset, y0, y1) in enumerate(steps):
        dx, dz = (x1 - x0) * inset, (z1 - z0) * inset
        part = (x0 + dx, x1 - dx, z0 + dz, z1 - dz)
        shell(walls, kit, part, y0 - 0.1, y1, look, "fblr" if level else sides, 0.9)
        for s in "fblr" if level else sides:
            with side((kit,), part, s) as half:
                floors = rows_of(y0 + (4.0 if level == 0 else 0.2), y1 - 0.4, 3.4)
                bays = max(2, round(2 * half / 2.3))
                panes(kit, half, floors, bays, 1.05, 2.0, 0.7, frame, margin=0.7)
                gap = (2 * half - 1.4) / bays
                kit.use("plaster", (0.74, 0.67, 0.56))
                for i in range(bays + 1):
                    x = -half + 0.7 + i * gap
                    y = y1 + (1.7 if i % 2 == 0 else 0.9)
                    w = 0.28 if i % 2 == 0 else 0.18
                    points = [(x - w, y0, 0.0), (x - w, y0, w), (x + w, y0, w), (x + w, y0, 0.0),
                              (x - w, y, 0.0), (x - w, y, w), (x + w, y, w), (x + w, y, 0.0)]
                    kit.add(points, [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [4, 5, 6, 7]],
                            [(0, y0), (w, y0), (w, y), (0, y), (0, y0), (2 * w, y0), (2 * w, y), (0, y), (0, y0),
                             (w, y0), (w, y), (0, y),
                             (0, 0), (0, w), (w, w), (w, 0)])
                band(kit, half, y1 - 0.1, 0.35, 0.2)
    # The lantern: lit from within, under a pointed roof of copper.
    mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
    r = min(x1 - x0, z1 - z0) * 0.17
    with kit.at(mx, top, mz):
        kit.use("plaster", STONE)
        kit.turned([(r * 1.25, 0.0), (r * 1.25, 1.2), (r, 1.2)], 8, 22.5)
        kit.use("plain", (0.1, 0.0, 0.7), "lit")
        kit.turned([(r * 0.9, 1.2), (r * 0.9, 4.0)], 8, 22.5)
        kit.use("plaster", STONE)
        for i in range(8):
            a = math.radians(22.5 + 45 * i)
            kit.tube([(math.sin(a) * r, 1.2, math.cos(a) * r), (math.sin(a) * r, 4.1, math.cos(a) * r)], 0.2, 4)
        kit.turned([(r * 1.15, 4.0), (r * 1.15, 4.4)], 8, 22.5)
        kit.use("slates", GREEN)
        kit.turned([(r * 1.2, 4.35), (r * 0.9, 5.2), (r * 0.28, 7.4), (0.0, 8.2)], 8, 22.5)
        kit.use("steel", things.ZINC)
        kit.tube([(0, 8.0, 0), (0, 13.0, 0)], [0.12, 0.03], 5)
        beacon(kit, 0.0, 13.1, 0.0, 0.16)


def beacon(kit, x, y, z, r=0.14):
    """A red light for whatever flies."""
    kit.use("plain", (1.0, 0.16, 0.1), "lamp")
    with kit.at(x, y, z):
        kit.turned([(0.0, -r), (r, 0.0), (0.0, r)], 6)


def mansard(kit, box, eave, high, tone, dormers="fl", lean=1.35, near=True):
    """A steep roof with a flat top and dormers, some of them lit."""
    x0, x1, z0, z1 = box
    o = 0.22
    low = [(x0 - o, eave, z1 + o), (x1 + o, eave, z1 + o), (x1 + o, eave, z0 - o), (x0 - o, eave, z0 - o)]
    i = lean
    up = [(x0 + i, eave + high, z1 - i), (x1 - i, eave + high, z1 - i), (x1 - i, eave + high, z0 + i),
          (x0 + i, eave + high, z0 + i)]
    for k in range(4):
        j = (k + 1) % 4
        kit.use("slates", tone)
        ring = [low[k], low[j], up[j], up[k]]
        long, steep = math.dist(low[k], low[j]), math.hypot(high, i + o)
        flat = [(0, 0), (long, 0), (long - i, steep), (i, steep)]
        with kit.light(3.0 if near else 0.0):
            kit.add(ring, [[0, 1, 2, 3]], flat, flat, [0], [(long, steep)])
    kit.use("plaster", (0.44, 0.45, 0.48))
    kit.add(up, [[0, 1, 2, 3]], [(q[0], -q[2]) for q in up])
    for s in dormers:
        with side((kit,), box, s) as half:
            count = max(1, round(2 * half / 3.1))
            for k in range(count):
                x = (k + 0.5) / count * 2 * half - half
                y, w, h = eave + 0.35, 0.62, 1.55
                kit.use("plain", (0.88, 0.86, 0.8))
                # The front, and cheeks that run back into the slope.
                _flat(kit, x - w, y, x + w, y + h, 0.02)
                back = -i * (h + 0.35) / high - 0.2
                for t in (-1, 1):
                    ring = [(x + t * w, y, 0.02), (x + t * w, y, back), (x + t * w, y + h, back),
                            (x + t * w, y + h, 0.02)]
                    kit.add(ring if t > 0 else ring[::-1], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
                b.pane(kit, x - w + 0.16, y + 0.2, x + w - 0.16, y + h - 0.15, 0.035)
                kit.use("plain", (0.92, 0.9, 0.85))
                _flat(kit, x - 0.03, y + 0.2, x + 0.03, y + h - 0.15, 0.045)
                _flat(kit, x - w + 0.16, y + 0.95, x + w - 0.16, y + 1.0, 0.045)
                kit.use("steel", things.ZINC)
                rows = [[(x + (w + 0.13) * u, y + h + 0.3 * (1 - u * u), z) for u in (-1, -0.5, 0.0, 0.5, 1)]
                        for z in (0.14, back - 0.2)]
                kit.surface(rows)
                kit.add([(x + (w + 0.1) * u, y + h + 0.3 * (1 - u * u) - 0.02, 0.1) for u in (-1, -0.5, 0.0, 0.5, 1)],
                        [[0, 4, 3, 2, 1][::1]],
                        [(0, 0)] * 5)


# --- what stands on roofs ---------------------------------------------------------------------------

def clutter(walls, kit, box, top, seed, near=False):
    """A hut over the stairs, machines, pipes, chimneys and aerials, drawn by
    chance."""
    rng = np.random.default_rng(seed)
    x0, x1, z0, z1 = box
    wide, deep = x1 - x0, z1 - z0

    def spot(margin=1.6):
        return float(rng.uniform(x0 + margin, x1 - margin)), float(rng.uniform(z0 + margin, z1 - margin))

    kit.density = 0.0
    hx, hz = x0 + wide * rng.uniform(0.25, 0.75), z0 + deep * rng.uniform(0.2, 0.45)
    w, d, h = rng.uniform(1.6, 2.4), rng.uniform(1.3, 1.9), rng.uniform(2.4, 3.2)
    kit.use("plaster", [STONE, SALT, (0.72, 0.71, 0.7)][seed % 3])
    kit.box((hx - w, top, hz - d), (hx + w, top + h, hz + d), 0.0, 1)
    kit.use("steel", things.ZINC)
    kit.box((hx - w - 0.15, top + h, hz - d - 0.15), (hx + w + 0.15, top + h + 0.14, hz + d + 0.15), 0.0, 0)
    kit.use("plain", (0.35, 0.36, 0.38))
    with kit.at(hx, top, hz + d):
        _flat(kit, -0.5, 0.0, 0.5, 2.1, 0.02)
        if rng.random() < 0.7:
            kit.use("plain", (0.2, 0.2, 0.6), "lit")
            _flat(kit, 0.75, 1.3, 1.35, 1.9, 0.02)
    for _ in range(int(rng.integers(2, 6)) if near else int(rng.integers(1, 3))):
        x, z = spot()
        w, d, h = rng.uniform(0.6, 1.3), rng.uniform(0.5, 0.9), rng.uniform(0.8, 1.5)
        kit.use("steel", (0.76, 0.78, 0.77)).shade(0.08)
        kit.box((x - w, top + 0.1, z - d), (x + w, top + h, z + d), 0.0, 0)
        kit.use("plain", (0.2, 0.21, 0.22))
        with kit.at(x, top, z + d):
            _flat(kit, -w * 0.8, 0.3, w * 0.6, h - 0.2, 0.01)
    if near:
        # Cowls, a hatch of glass, a walk of boards, a dish.
        for _ in range(int(rng.integers(2, 5))):
            x, z = spot(1.0)
            kit.use("steel", things.PALE).shade(0.08)
            with kit.at(x, top, z):
                kit.turned([(0.16, 0.0), (0.16, 0.8), (0.3, 0.86), (0.24, 1.06), (0.0, 1.14)], 8)
        x, z = spot(2.0)
        kit.use("plaster", (0.5, 0.5, 0.52))
        kit.box((x - 1.3, top, z - 0.8), (x + 1.3, top + 0.35, z + 0.8), 0.0, 0)
        for s in (-1, 1):
            kit.use("plain", (0.2, float(rng.uniform(0.1, 1.0)), 0.4), "lit")
            ring = [(x - 1.25, top + 0.36, z + s * 0.75), (x + 1.25, top + 0.36, z + s * 0.75),
                    (x + 1.0, top + 0.75, z), (x - 1.0, top + 0.75, z)]
            kit.add(ring if s > 0 else ring[::-1], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
        kit.use("timber", (0.6, 0.52, 0.44))
        kit.box((x0 + 1.0, top, z1 - 2.0), (x1 - 1.0, top + 0.08, z1 - 1.1), 0.0, 0)
    x, z = hx, hz
    with kit.at(x, top + h + 0.1, z):
        kit.use("steel", (0.62, 0.64, 0.65))
        up = rng.uniform(2.0, 4.5)
        kit.tube([(0.6, 0, 0), (0.6, up, 0)], 0.045, 3)
        for i in range(3):
            y = up - 0.2 - i * 0.5
            kit.tube([(0.6 - 0.5 + i * 0.1, y, 0.1), (0.6 + 0.5 - i * 0.1, y, -0.1)], 0.025, 3)
    if near and rng.random() < 0.6:
        x, z = spot(2.2)
        backs.chimney(walls, kit, x, z, top + 1.9, 1.5, 4)


# --- whole neighbours -------------------------------------------------------------------------------

def generic(walls, kit, box, top, seed, sides, full=False):
    """A house further away, of a kind and in colours that follow its
    number."""
    looks = [("plaster", "own", SALT), ("plaster", "wall", (1, 1, 1)), ("concrete", "own", (0.84, 0.82, 0.78)),
             ("plaster", "wall_2", (1, 1, 1)), ("plaster", "own", (0.74, 0.6, 0.52)),
             ("plaster", "own", (0.8, 0.74, 0.62))]
    look = looks[seed % 6]
    kind = seed * 7 % 10
    if kind < 4:
        old(walls, kit, box, top, look, sides, full=full, frame=1 if full else 0)
        if seed % 3 == 0:
            mansard(kit, box, top + 0.75, 2.9, [(0.62, 0.63, 0.68), (0.78, 0.52, 0.44)][seed % 2],
                    sides.replace("r", "")[:2], near=False)
            return
    elif kind < 8:
        slab(walls, kit, box, top, look, sides, full=full, frame=1 if full else 0, seed=seed,
             rail=((1, 1, 1), "accent") if seed % 11 == 4 else None)
    else:
        office(walls, kit, box, top, sides, seed=seed, full=full,
               tone=[(0.5, 0.56, 0.6), (0.62, 0.57, 0.5), (0.42, 0.5, 0.5)][seed % 3])
    clutter(walls, kit, box, top, seed)
