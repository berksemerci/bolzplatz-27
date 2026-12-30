# SPDX-License-Identifier: GPL-2.0-or-later
"""Terraced houses: two storeys wall to wall under tiled roofs, each a little
unlike its neighbour, with a garden as deep as a step in front. Imported by
gathered.py.

A house is written into two kits at once, `walls` for brick and `kit` for
everything else. It stands with the middle of its front on the origin and
faces positive z.
"""
import math

import numpy as np

import backs
import buildings as b
import fronts

WHITE = (0.94, 0.92, 0.87)
OAK = (0.3, 0.24, 0.19)
POT = (0.74, 0.46, 0.33)
DOORS = [((1, 1, 1), "accent"), ((0.22, 0.36, 0.3), "own"), ((0.5, 0.2, 0.17), "own"), ((1, 1, 1), "accent"),
         ((0.24, 0.31, 0.44), "own"), ((0.82, 0.68, 0.32), "own"), ((0.5, 0.36, 0.24), "own")]
ROOFS = [b.TILE, (0.95, 0.52, 0.4), (0.98, 0.66, 0.52), b.SLATE, (0.9, 0.5, 0.4)]
LEAF = (0.8, 1.0, 0.72)
ROSES = [(0.93, 0.6, 0.68), (0.96, 0.9, 0.86), (0.85, 0.28, 0.3), (0.96, 0.78, 0.42)]


def _flat(kit, x0, y0, x1, y1, z):
    kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
            [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


# --- what grows -------------------------------------------------------------------------

def hedge(kit, x0, x1, high=0.95, deep=0.5, step=0.22):
    """A clipped hedge along x, its middle at z 0."""
    kit.use("moss", LEAF).shade(0.1)
    profile = [(0.5, 0.0), (0.54, 0.45), (0.5, 0.85), (0.34, 1.0), (-0.34, 1.0), (-0.5, 0.85), (-0.54, 0.45),
               (-0.5, 0.0)]
    count = max(2, round((x1 - x0) / step))
    rows = []
    for z, y in profile:
        row = []
        for i in range(count + 1):
            end = 0.82 if i in (0, count) else 1.0
            row.append((x0 + (x1 - x0) * i / count + kit.between(-0.03, 0.03),
                        y * high * (0.5 + 0.5 * end) + kit.between(-0.035, 0.035) * (y > 0),
                        z * deep * end + kit.between(-0.035, 0.035)))
        rows.append(row)
    kit.surface(rows)
    for i, flip in ((0, True), (count, False)):
        ring = [row[i] for row in rows]
        kit.add(ring if not flip else ring[::-1], [list(range(len(ring)))], [(p[2], p[1]) for p in ring])


def bush(kit, size=0.4, flowers=None, count=16):
    """A round shrub of small tufts of leaves, some of them in flower."""
    for i in range(count):
        a, up = i * 2.39996, 1.0 - 1.5 * (i + 0.5) / count
        flat = math.sqrt(1 - up * up) * size * 0.72
        r = size * kit.between(0.34, 0.5)
        kit.use("moss", LEAF).shade(0.22)
        with kit.at(math.sin(a) * flat, size * (0.62 + up * 0.62), math.cos(a) * flat, turn=i * 47, tilt=i * 31):
            kit.turned([(0.0, -r * 0.8), (r, 0.0), (0.0, r * 0.8)], 5)
        if flowers is not None and i % 2 == 0:
            kit.use("plain", flowers).shade(0.1)
            with kit.at(math.sin(a) * flat * 1.55, size * (0.68 + up * 0.95), math.cos(a) * flat * 1.55, turn=i * 33):
                kit.turned([(0.0, -0.05), (0.075, 0.0), (0.0, 0.05)], 5)


def climber(kit, path, tone, dense=9, wide=0.3):
    """A rose trained up a wall along `path`, points of x and y."""
    path = np.asarray(path, dtype=float)
    kit.use("bark", (0.7, 0.6, 0.5))
    kit.tube([(x, y, 0.06) for x, y in path], np.linspace(0.035, 0.012, len(path)), 5)
    for a, c in zip(path, path[1:]):
        count = max(2, round(np.linalg.norm(c - a) * dense))
        for i in range(count):
            x, y = a + (c - a) * (i + kit.between(0.0, 1.0)) / count
            x, y = x + kit.between(-wide, wide), y + kit.between(-wide, wide) * 0.8
            r = kit.between(0.09, 0.17)
            kit.use("moss", LEAF).shade(0.2)
            with kit.at(x, max(y, 0.15), kit.between(0.04, 0.12), turn=kit.between(0, 90), tilt=kit.between(-30, 30)):
                kit.turned([(0.0, -r), (r, 0.0), (0.0, r)], 5)
            if i % 2 == 0:
                kit.use("plain", tone).shade(0.1)
                with kit.at(x + kit.between(-0.1, 0.1), max(y, 0.2), kit.between(0.15, 0.22),
                            turn=kit.between(0, 90)):
                    kit.turned([(0.0, -0.05), (0.07, 0.0), (0.0, 0.05)], 5)


def bed(kit, wide, deep=0.34, high=0.26, dense=1.0):
    """Flowers of all colours in a strip along x, close together."""
    for i in range(round(wide * 24 * dense)):
        r = kit.between(0.05, 0.095)
        kit.use("moss", LEAF).shade(0.25)
        with kit.at(kit.between(-wide / 2, wide / 2), kit.between(0.02, high * 0.6), kit.between(-deep / 2, deep / 2),
                    turn=kit.between(0, 90), tilt=kit.between(-35, 35)):
            kit.turned([(0.0, -r), (r, 0.0), (0.0, r * 1.3)], 5)
    tones = [*ROSES, (0.62, 0.5, 0.82), (0.97, 0.95, 0.9)]
    for i in range(round(wide * 17 * dense)):
        x = kit.between(-wide / 2, wide / 2)
        r = kit.between(0.03, 0.05)
        # The same kind grows together.
        kit.use("plain", tones[int((x + wide) * 2.3 + kit.between(0.0, 1.4)) % len(tones)]).shade(0.12)
        with kit.at(x, kit.between(high * 0.6, high * 1.15), kit.between(-deep / 2, deep / 2),
                    turn=kit.between(0, 90), tilt=kit.between(0, 35)):
            kit.turned([(0.0, -r * 0.6), (r, 0.0), (0.0, r * 0.6)], 5)


# --- the front of a house -----------------------------------------------------------------

CLOTH = [(0.92, 0.89, 0.82), (0.86, 0.78, 0.62), (0.72, 0.76, 0.7), (0.9, 0.72, 0.66), (0.66, 0.72, 0.8)]


def curtains(kit, x, y, wide, high, z):
    """What hangs behind the glass whose place is `z`: drawn aside, a blind
    half down, or lace over the lower half."""
    kind = kit.rng.random()
    kit.use("canvas", CLOTH[int(kit.rng.integers(len(CLOTH)))], size=0.5)
    if kind < 0.6:
        for s in (-1, 1):
            x0, x1 = sorted((x + s * wide * 0.25, x + s * wide * 0.47))
            _flat(kit, x0, y + 0.05, x1, y + high - 0.05, z + 0.006)
    elif kind < 0.78:
        _flat(kit, x - wide * 0.46, y + high * 0.58, x + wide * 0.46, y + high - 0.05, z + 0.006)
    elif kind < 0.92:
        kit.use("canvas", CLOTH[0], size=0.5)
        _flat(kit, x - wide * 0.46, y + 0.05, x + wide * 0.46, y + high * 0.48, z + 0.006)


def display(kit, a, c, what):
    """What lies in the window of a shop: shelves with loaves, cakes and pots
    of tea, or books."""
    for y in (1.18, 1.62, 2.02):
        kit.use("plain", (0.74, 0.6, 0.44))
        kit.box((a + 0.09, y - 0.03, -0.098), (c - 0.09, y, -0.035), 0.0, 0)
        x = a + 0.22
        while x < c - 0.2:
            if what == "bread":
                long = kit.between(0.1, 0.17)
                kit.use("plaster", (0.82, 0.55, 0.27)).shade(0.16)
                with kit.at(x - long, y + 0.055, -0.07, roll=-90):
                    kit.turned([(0.0, 0.0), (0.05, 0.03), (0.06, long), (0.05, 2 * long - 0.03), (0.0, 2 * long)], 6,
                               squash=(1.0, 0.6))
                x += 2 * long + 0.05
            elif what == "cup":
                kit.use("plain", [(0.96, 0.93, 0.88), (0.9, 0.62, 0.62), (0.62, 0.42, 0.3),
                                  (0.95, 0.85, 0.6)][int(kit.rng.integers(4))])
                r = kit.between(0.07, 0.11)
                with kit.at(x, y, -0.066):
                    kit.turned([(r, 0.0), (r, 0.1), (r * 0.5, 0.15), (0.0, 0.17)], 8, squash=(1.0, 0.3))
                x += 2 * r + 0.09
            else:
                thick = kit.between(0.03, 0.06)
                kit.use("plain", [(0.6, 0.24, 0.2), (0.24, 0.36, 0.5), (0.78, 0.66, 0.4), (0.3, 0.42, 0.32),
                                  (0.86, 0.82, 0.74)][int(kit.rng.integers(5))])
                kit.box((x, y, -0.095), (x + thick, y + kit.between(0.18, 0.27), -0.04), 0.0, 1)
                x += thick + (0.004 if kit.rng.random() < 0.85 else 0.16)


def door(kit, x, paint, by, kind=0, near=True, high=2.12):
    """A panelled door with a light above it, a step, and over it a hood on
    brackets, a small roof of tiles or nothing but a lintel."""
    top = high + 0.38
    if not near:
        kit.use("plain", paint, by)
        _flat(kit, x - 0.48, 0.12, x + 0.48, high, -0.1)
        b.pane(kit, x - 0.48, high + 0.06, x + 0.48, top, -0.1)
        kit.use("concrete", b.STONE)
        kit.box((x - 0.65, 0.0, -0.1), (x + 0.65, 0.12, 0.4), 0.0, 0)
        return
    kit.use("plain", WHITE)
    kit.box((x - 0.55, 0.12, -0.14), (x - 0.47, top, -0.04), 0.0, 1)
    kit.box((x + 0.47, 0.12, -0.14), (x + 0.55, top, -0.04), 0.0, 1)
    kit.box((x - 0.47, high, -0.14), (x + 0.47, high + 0.07, -0.04), 0.0, 0)
    b.pane(kit, x - 0.47, high + 0.07, x + 0.47, top, -0.11)
    kit.use("plain", paint, by)
    kit.box((x - 0.47, 0.12, -0.14), (x + 0.47, high, -0.09), 0.0, 1)
    kit.use("plain", tuple(c * 0.82 for c in paint), by)
    for s in (-1, 1):
        for low, high_ in ((0.28, 0.86), (1.0, 1.95) if kind != 1 else (1.0, 1.3)):
            kit.box((x + s * 0.22 - 0.15, low, -0.09), (x + s * 0.22 + 0.15, high_, -0.075), 0.0, 1)
    if kind == 1:
        b.pane(kit, x - 0.33, 1.42, x + 0.33, 1.98, -0.085)
    kit.use("plain", (0.85, 0.68, 0.32))
    with kit.at(x + 0.38, 1.08, -0.07):
        kit.turned([(0.0, -0.035), (0.035, 0.0), (0.0, 0.035)], 7)
    kit.box((x - 0.12, 0.92, -0.09), (x + 0.12, 0.98, -0.07), 0.0, 0)
    kit.use("concrete", b.STONE)
    kit.box((x - 0.68, 0.0, -0.12), (x + 0.68, 0.12, 0.42), 0.02, 0)
    kit.box((x - 0.72, top, -0.12), (x + 0.72, top + 0.16, 0.05), 0.0, 0)
    if kind == 0:
        # A flat hood on two curled brackets.
        kit.use("plain", WHITE)
        kit.box((x - 0.82, top + 0.16, -0.02), (x + 0.82, top + 0.25, 0.56), 0.015, 0)
        kit.use("steel", (0.42, 0.44, 0.45))
        kit.box((x - 0.86, top + 0.25, -0.02), (x + 0.86, top + 0.28, 0.6), 0.0, 0)
        for s in (-1, 1):
            kit.use("plain", WHITE)
            kit.tube([(x + s * 0.66, top - 0.28, 0.03), (x + s * 0.66, top - 0.1, 0.12),
                      (x + s * 0.66, top + 0.14, 0.4)],
                     [0.035, 0.045, 0.05], 5)
    elif kind == 2:
        # A little gable of tiles on posts of oak.
        for s in (-1, 1):
            kit.use("plain", OAK)
            kit.box((x + s * 0.78 - 0.05, 0.0, 0.66), (x + s * 0.78 + 0.05, top + 0.06, 0.76), 0.012, 1)
            kit.box((x + s * 0.78 - 0.05, top + 0.0, -0.02), (x + s * 0.78 + 0.05, top + 0.1, 0.86), 0.0, 2)
        kit.box((x - 0.88, top + 0.0, 0.66), (x + 0.88, top + 0.1, 0.76), 0.0, 0)
        for s in (-1, 1):
            kit.use("slates", b.TILE)
            kit.surface([[(x + s * 1.0, top + 0.06, 0.92), (x + s * 1.0, top + 0.06, 0.0)],
                         [(x, top + 0.68, 0.92), (x, top + 0.68, 0.0)]], flip=s < 0)
            kit.use("plain", WHITE)
            kit.beam((x + s * 1.0, top + 0.02, 0.9), (x, top + 0.62, 0.9), 0.05, 0.12, 0.0)


def bay(kit, x, wide, by, paint, near=True):
    """A bay window under a roof of lead."""
    half, inner, out = wide / 2, wide / 2 - 0.42, 0.62
    ring = [(-half, 0.0), (-inner, out), (inner, out), (half, 0.0)]
    for low, top, grow in ((0.0, 0.82, 0.0), (2.36, 2.56, 0.0)):
        for a, c in zip(ring, ring[1:]):
            kit.use("plaster", paint, by)
            kit.surface([[(x + px, y, pz) for px, pz in (a, c)] for y in (low, top)])
    for y, over, thick in ((0.78, 0.06, 0.08), (2.56, 0.12, 0.09)):
        kit.use("concrete" if y < 1 else "plain", b.STONE if y < 1 else WHITE)
        shape = [(x - half - over, 0.0), (x - inner - over * 0.5, out + over), (x + inner + over * 0.5, out + over),
                 (x + half + over, 0.0)]
        kit.solid([(px, y, pz) for px, pz in shape] + [(px, y + thick, pz) for px, pz in shape],
                  [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], 0.0)
    kit.use("steel", (0.5, 0.53, 0.55))
    top = [(-half - 0.1, 0.0), (-inner - 0.05, out + 0.1), (inner + 0.05, out + 0.1), (half + 0.1, 0.0)]
    peak = [(-half + 0.3, 0.0), (-inner + 0.2, 0.05), (inner - 0.2, 0.05), (half - 0.3, 0.0)]
    kit.surface([[(x + px, 2.65, pz) for px, pz in top], [(x + px, 2.98, pz) for px, pz in peak]])
    for (ax, az), (cx, cz) in zip(ring, ring[1:]):
        long = math.hypot(cx - ax, cz - az)
        turn = -math.degrees(math.atan2(cz - az, cx - ax))
        with kit.at(x + (ax + cx) / 2, 0.0, (az + cz) / 2, turn=turn):
            b.window(kit, 0.0, 0.86, long - 0.06, 1.5, z=-0.03, across=3 if long > 1.0 else 1, up=2, paint=WHITE,
                     stone=False, plain=not near, sharp=True)
            if near and long > 1.0:
                curtains(kit, 0.0, 0.86, long - 0.06, 1.5, -0.03)


def beams(kit, half, low, high, windows, peak=0.0):
    """Oak in the wall of an upper floor: posts, rails and braces, around the
    openings `windows` (x, y, width, height)."""
    def bar(p, q, wide=0.15):
        kit.use("plain", OAK).shade(0.1)
        kit.beam((*p, 0.01), (*q, 0.01), 0.06, wide, 0.0)
    for y in (low + 0.08, high - 0.09):
        bar((-half, y), (half, y), 0.18)
    posts = [-half + 0.08, half - 0.08]
    for x, y, w, h in windows:
        for s in (-1, 1):
            posts.append(x + s * (w / 2 + 0.09))
        bar((x - w / 2 - 0.1, y - 0.18), (x + w / 2 + 0.1, y - 0.18), 0.13)
    for x in posts:
        bar((x, low + 0.1), (x, high - 0.1))
    if windows:
        first, last = min(windows), max(windows)
        for s, x, w in ((-1, first[0], first[2]), (1, last[0], last[2])):
            edge = x + s * (w / 2 + 0.18)
            if abs(s * half - edge) > 0.3:
                bar((s * (half - 0.14), high - 0.2), (edge, low + 0.35), 0.12)
    if peak > 0.0:
        bar((0.0, high), (0.0, high + peak - 0.2))
        for s in (-1, 1):
            bar((s * half * 0.55, high), (s * half * 0.28, high + peak * 0.62), 0.12)
        bar((-half * 0.5, high + peak * 0.44), (half * 0.5, high + peak * 0.44), 0.13)


def casing(kit, x0, y0, x1, y1, z, wide=0.12, deep=0.05):
    """Boards around an opening. A wall behind a window takes its light from
    places the window covers and would be dark."""
    for low, top in (((x0 - wide, y0 - wide), (x0, y1 + wide)), ((x1, y0 - wide), (x1 + wide, y1 + wide)),
                     ((x0, y0 - wide), (x1, y0)), ((x0, y1), (x1, y1 + wide))):
        kit.box((*low, z), (*top, z + deep), 0.0)


def dormer(kit, x, eave, near, tint):
    """A window in the roof with a small gable of its own."""
    y, z = eave + 0.62, -0.72
    kit.use("plain", WHITE)
    kit.box((x - 0.62, y - 0.25, z - 1.7), (x + 0.62, y + 1.12, z), 0.0)
    casing(kit, x - 0.45, y, x + 0.45, y + 1.0, z, 0.17)
    kit.solid([(x - 0.62, y + 1.12, z), (x + 0.62, y + 1.12, z), (x, y + 1.66, z),
               (x - 0.62, y + 1.12, z - 0.1), (x + 0.62, y + 1.12, z - 0.1), (x, y + 1.66, z - 0.1)],
              [[0, 1, 2], [5, 4, 3], [1, 0, 3, 4], [2, 1, 4, 5], [0, 2, 5, 3]], 0.0)
    for s in (-1, 1):
        kit.use("slates", tint)
        kit.surface([[(x + s * 0.8, y + 1.0, z + 0.18), (x + s * 0.8, y + 1.0, z - 2.1)],
                     [(x, y + 1.72, z + 0.18), (x, y + 1.72, z - 2.6)]], flip=s < 0)
    b.window(kit, x, y, 0.9, 1.0, z=z + 0.03, up=2, paint=WHITE, stone=False, plain=not near, sharp=True)


def stack(walls, kit, x, z, top, wide=0.9, pots=3, near=True):
    """A chimney with its pots."""
    if near:
        backs.chimney(walls, kit, x, z, top, wide, pots)
        return
    with walls.light(0.0):
        walls.use("brick", b.BRICK[1])
        walls.box((x - wide / 2, top - 2.2, z - 0.3), (x + wide / 2, top, z + 0.3), 0.0, 1)
    with kit.light(0.0):
        for i in range(pots):
            kit.use("plaster", POT)
            with kit.at(x + (i - (pots - 1) / 2) * 0.27, top, z):
                kit.turned([(0.1, 0.0), (0.09, 0.36), (0.0, 0.36)], 5)


# --- a house ------------------------------------------------------------------------------

def house(walls, kit, wide, seed, kind="plain", look=("plaster", "wall", (1, 1, 1)), side=1, shop=None, near=True,
          flat=False, density=8.0, shutter=None, flowers=True, ends=(), hidden=False, stripes=False, deep=8.0,
          rose=False):
    """One house of a row. `kind`: plain, bay, gable or dormer. `side`: where
    its door is, -1 or 1. `stripes`: an upper floor of oak and plaster.
    `shop`: bread, cup, book or None. `near`: with all one sees from across
    the street; `flat`: the frames of its windows are. `hidden`: other houses
    hide its lower floor. `ends`: the sides (-1, 1) no other house leans on.
    Returns where its door is."""
    rng = np.random.default_rng(seed)
    half = wide / 2
    eave = 5.45 + float(rng.uniform(-0.22, 0.28)) + (0.35 if shop else 0.0)
    layer, by, paint = look
    surface = walls if layer == "brick" else kit
    tint = ROOFS[seed % len(ROOFS)]
    plain = flat or not near
    door_x = side * (half - (0.95 if shop else 0.98))
    room = -side * (0.98 if not shop else 0.88)
    up_y, up_h = (3.78, 1.32) if shop else (3.4, 1.36)
    up_x = [0.0] if kind == "gable" and wide < 5.0 else [-half * 0.48, half * 0.48]
    up_w = 1.02
    holes, low_panes = [], []
    if not hidden:
        holes.append((door_x - 0.55, 0.12 if not shop else 0.0, door_x + 0.55, 2.5))
        if shop:
            a, c = sorted((-side * (half - 0.35), side * (half - 1.75)))
            holes.append((a, 0.45, c, 2.75))
        elif kind == "bay":
            pass
        else:
            holes.append((room - 0.72, 0.86, room + 0.72, 2.32))
            low_panes.append((room, 0.86, 1.44, 1.46))
    above = [(x, up_y, up_w, up_h) for x in up_x]
    holes += [(x - w / 2, y, x + w / 2, y + h) for x, y, w, h in above]
    rise = 3.0 if kind != "gable" else half * 1.02
    with surface.light(density):
        b.wall(surface, -half, half, 0.0, eave, holes, gable=rise if kind == "gable" else 0.0, layer=layer, by=by,
               paint=paint, deep=0.14)
    # The sides, and the back with a few windows.
    for s, turn in ((1, 90), (-1, -90)):
        openings = []
        if s in ends and kind != "gable":
            openings = [(-0.5 - 1.4, 0.9, 0.5 - 1.4, 2.3), (0.9, 3.4, 1.9, 4.7), (-1.9, 3.4, -0.9, 4.7)]
        with surface.at(s * half, 0.0, -deep / 2, turn=turn), surface.light(density * 0.7 if s in ends else 0.8):
            b.wall(surface, -deep / 2, deep / 2, 0.0, eave, openings, gable=3.0 if kind != "gable" else 0.0,
                   layer=layer, by=by, paint=paint)
        with kit.at(s * half, 0.0, -deep / 2, turn=turn):
            for x0, y0, x1, y1 in openings:
                b.window(kit, (x0 + x1) / 2, y0, x1 - x0, y1 - y0, paint=WHITE, up=2, plain=plain, sharp=True)
    with b.both(walls, kit, 0.0, 0.0, -deep, turn=180):
        with surface.light(0.8):
            b.wall(surface, -half, half, 0.0, eave, gable=rise if kind == "gable" else 0.0, layer=layer, by=by,
                   paint=paint)
        for x in (-half * 0.5, half * 0.45):
            backs._far_window(kit, x, 3.4, 1.0, 1.25, False)
    for x, y, w, h in low_panes + above:
        b.window(kit, x, y, w, h, z=-0.12, across=3 if w > 1.3 else 2, up=2, paint=WHITE, plain=plain, sharp=True)
        if near:
            with kit.light(0.0):
                curtains(kit, x, y, w, h, -0.12)
    with kit.light(0.0):
        door_paint, door_by = DOORS[(seed * 3 + int(rng.integers(0, 2))) % len(DOORS)]
        if not hidden:
            door(kit, door_x, door_paint, door_by, int(rng.integers(0, 3)) if not shop else 1, near)
            if kind == "bay":
                bay(kit, room, 2.35, by, paint, near and not flat)
            # The foot of the wall, painted dark against splashes.
            kit.use("concrete", (0.6, 0.57, 0.53))
            for a, c in sorted([(-half, door_x - 0.68), (door_x + 0.68, half)]):
                if c - a > 0.15:
                    kit.box((a, 0.0, -0.02), (c, 0.34, 0.03), 0.0, 0)
        if shop:
            a, c = holes[1][0], holes[1][2]
            tone = [(0.2, 0.34, 0.29), (0.46, 0.25, 0.18), (0.24, 0.3, 0.42)][seed % 3]
            fronts._shop(kit, a=a, c=c, tone=tone, what=shop, near=near, half=half, door=0 if side < 0 else 1)
            if near:
                display(kit, a, c, shop)
        if stripes:
            beams(kit, half, 2.78 if not shop else 3.4, eave, above, rise if kind == "gable" else 0.0)
        if shutter is not None:
            for x, y, w, h in above:
                fronts.shutters(kit, x, y, w, h, *shutter, near=near and not flat)
        if flowers and near:
            for x, y, w, h in above + low_panes:
                if rng.random() < 0.45:
                    with kit.at(x, y - 0.03, 0.15):
                        fronts.blooms(kit, w * 0.9, 11, (0.5, 0.4, 0.3))
        if near and kind != "gable":
            # Gutter and pipe.
            kit.use("steel", (0.36, 0.38, 0.37))
            kit.tube([(-half, eave - 0.06, 0.32), (half, eave - 0.06, 0.32)], 0.06, 5)
            x = -side * (half - 0.12)
            kit.tube([(x, eave - 0.1, 0.3), (x, eave - 0.4, 0.07), (x, 0.1, 0.07)], 0.04, 5)
            kit.use("plain", WHITE)
            kit.box((-half, eave - 0.22, 0.2), (half, eave - 0.03, 0.26), 0.0, 0)
        if rose and near:
            tone = ROSES[seed % len(ROSES)]
            x = (door_x + room) / 2
            climber(kit, [(x, 0.0), (x + 0.05, 1.3), (x - 0.05, 2.75), (x - side * 0.5, 3.05), (x - side * 1.9, 3.1)],
                    tone, wide=0.24)
            climber(kit, [(x, 2.6), (x + side * 0.9, 3.0), (x + side * 1.7, 3.05)], tone, wide=0.2)
        if near and rng.random() < 0.6 and not shop:
            with kit.at(door_x - side * 0.86, 2.05, 0.02):
                b.wall_lamp(kit)
    if kind == "gable":
        coarse, kit.coarse = kit.coarse, kit.coarse or not near
        b.roof(kit, half, eave, eave + rise, 0.0, -deep, over=0.2, density=3.0 if near else 1.0, paint=tint)
        kit.coarse = coarse
        ridge = eave + rise
    else:
        ridge = eave + 3.0
        backs.slope(kit, -half - 0.02, half + 0.02, eave, ridge, 0.0, -deep / 2, paint=tint,
                    density=3.0 if near else 1.0)
        backs.slope(kit, -half - 0.02, half + 0.02, eave, ridge, -deep, -deep / 2, paint=tint, density=0.8)
        with kit.light(0.0):
            kit.use("slates", tuple(p * 0.86 for p in tint))
            kit.tube([(-half, ridge, -deep / 2), (half, ridge, -deep / 2)], 0.11, 5 if near else 4)
            if kind == "dormer":
                dormer(kit, -side * half * 0.1, eave, near and not flat, tint)
            for s in ends:
                # Boards along the gable.
                kit.use("plain", WHITE)
                for z in (0.28, -deep - 0.28):
                    low = eave - 0.21
                    kit.beam((s * (half + 0.03), low - 0.06, z), (s * (half + 0.03), ridge - 0.06, -deep / 2),
                             0.05, 0.18, 0.0)
    stack(walls, kit, -side * (half - 0.45), -deep / 2, ridge + 0.95, 0.86, 3 if near else 2, near)
    return door_x


# --- the step of garden in front -------------------------------------------------------------

def garden(walls, kit, wide, door_x, seed, deep=1.6, near=True, look=("brick", "own", b.BRICK[0]), edge=False):
    """A strip as deep as a step between a house and the pavement: a low wall,
    pickets or railings with a gate, and what grows behind it."""
    half = wide / 2
    if not near:
        with walls.light(0.8):
            walls.use("brick", look[2] if look[0] == "brick" else b.BRICK[1],
                      look[1] if look[0] == "brick" else "own")
            walls.box((-half, 0.0, deep - 0.2), (half, 0.62, deep), 0.0, 0)
        return
    rng = np.random.default_rng(seed + 900)
    gate = 0.56
    parts = [(a, c) for a, c in ((-half, door_x - gate), (door_x + gate, half)) if c - a > 0.12]
    style = seed % 3
    z = deep - 0.1
    layer, by, paint = look
    for a, c in parts:
        high = 0.62 if style == 0 else 0.3
        with walls.light(5.0):
            walls.use("brick", paint if layer == "brick" else b.BRICK[seed % 3], by if layer == "brick" else "own")
            walls.box((a, -0.05, z - 0.1), (c, high, z + 0.1), 0.0, 0)
        kit.density = 0.0
        kit.use("concrete", b.STONE)
        kit.box((a - 0.01, high, z - 0.13), (c + 0.01, high + 0.07, z + 0.13), 0.012, 0)
        if style == 1:
            count = max(2, round((c - a) / 0.15))
            for i in range(count):
                x = a + (i + 0.5) * (c - a) / count
                kit.use("iron", (0.4, 0.45, 0.45))
                kit.box((x - 0.011, 0.37, z - 0.011), (x + 0.011, 0.98, z + 0.011), 0.0, 1)
                with kit.at(x, 0.98, z):
                    kit.turned([(0.022, 0.0), (0.0, 0.08)], 4)
            for y in (0.46, 0.88):
                kit.box((a, y, z - 0.014), (c, y + 0.03, z + 0.014), 0.0, 0)
        elif style == 2:
            count = max(2, round((c - a) / 0.165))
            for i in range(count):
                x = a + (i + 0.5) * (c - a) / count
                kit.use("plain", WHITE).shade(0.05)
                kit.prism([(x - 0.045, 0.4), (x + 0.045, 0.4), (x + 0.045, 0.97), (x, 1.04), (x - 0.045, 0.97)],
                          z - 0.0, z + 0.022, 0.0, 1)
            kit.use("plain", WHITE)
            for y in (0.5, 0.82):
                kit.box((a, y, z - 0.04), (c, y + 0.07, z), 0.0, 0)
    for s in (-1, 1):
        x = door_x + s * (gate + 0.1)
        if abs(x) < half + 0.05:
            with walls.light(5.0):
                walls.use("brick", paint if layer == "brick" else b.BRICK[seed % 3],
                          by if layer == "brick" else "own")
                walls.box((x - 0.13, -0.05, z - 0.14), (x + 0.13, 1.02, z + 0.14), 0.0, 1)
            kit.use("concrete", b.STONE)
            kit.box((x - 0.17, 1.02, z - 0.18), (x + 0.17, 1.1, z + 0.18), 0.015, 0)
    # The gate, ajar at some.
    kit.density = 0.0
    with kit.at(door_x - gate + 0.03, 0.0, z, turn=-float(rng.choice([0.0, 8.0, 38.0]))):
        long = 2 * gate - 0.08
        if style == 1:
            for i in range(8):
                kit.use("iron", (0.4, 0.45, 0.45))
                x = i * long / 7
                kit.box((x - 0.011, 0.08, -0.011), (x + 0.011, 0.95, 0.011), 0.0, 1)
            for y in (0.14, 0.85):
                kit.box((0.0, y, -0.014), (long, y + 0.03, 0.014), 0.0, 0)
        else:
            for i in range(7):
                kit.use("plain", (1, 1, 1) if style == 0 else WHITE, "accent" if style == 0 else "own").shade(0.05)
                x = (i + 0.5) * long / 7
                kit.box((x - 0.05, 0.08, 0.0), (x + 0.05, 0.86 + 0.08 * math.sin((i + 0.5) / 7 * math.pi), 0.022),
                        0.0, 1)
            for y in (0.2, 0.68):
                kit.box((0.0, y, -0.035), (long, y + 0.07, 0.0), 0.0, 0)
    # The wall towards the neighbour.
    with walls.light(3.0):
        walls.use("brick", b.BRICK[seed % 3])
        walls.box((-half - 0.06, -0.05, 0.0), (-half + 0.06, 0.62, z - 0.1), 0.0, 2)
        if edge:
            walls.box((half - 0.12, -0.05, 0.0), (half, 0.62, z - 0.1), 0.0, 2)
    # What grows.
    a, c = max(parts, key=lambda p: p[1] - p[0])
    look_ = int(rng.integers(0, 4))
    if look_ == 0:
        with kit.at(0.0, 0.0, z - 0.42):
            hedge(kit, a + 0.12, c - 0.1, 0.95 + rng.uniform(-0.1, 0.12), 0.42)
    elif look_ == 1:
        for t, size in ((0.2, 0.4), (0.52, 0.34), (0.82, 0.44)):
            with kit.at(a + (c - a) * t, 0.0, z - 0.55):
                bush(kit, size, ROSES[int(rng.integers(0, 4))] if t != 0.52 else None)
    else:
        with kit.at((a + c) / 2, 0.02, z - 0.55):
            bed(kit, c - a - 0.4, 0.6, 0.3)
        with kit.at(a + 0.5, 0.0, 0.42):
            bush(kit, 0.42, ROSES[seed % 4])
    if rng.random() < 0.6:
        import yard
        for k in range(2):
            with kit.at(door_x + (0.84 if door_x < 0 else -0.84), 0.0, 0.25 + k * 0.36):
                yard.pot(kit, 0.3 - k * 0.06)
                with kit.at(0.0, 0.1 - k * 0.04, 0.0):
                    fronts.blooms(kit, 0.24, 6, None)


# --- rows ---------------------------------------------------------------------------------------

LOOKS = [("plaster", "wall", (1, 1, 1)), ("brick", "own", b.BRICK[2]), ("plaster", "wall_2", (1, 1, 1)),
         ("brick", "wall", (1.0, 0.98, 0.95)), ("plaster", "wall", (0.96, 0.98, 1.0)), ("brick", "own", b.BRICK[0]),
         ("plaster", "wall_2", (0.97, 0.95, 0.92))]
KINDS = ["bay", "plain", "gable", "dormer", "plain", "bay", "dormer"]
SHUTTERS = [None, ((1, 1, 1), "accent"), None, ((0.3, 0.42, 0.36), "own"), None, None, ((0.8, 0.8, 0.8), "accent")]


def row(walls, kit, x0, x1, seed, near=True, flat=False, density=6.0, first=0, shops=(), hidden=False, gardens=True):
    """Houses wall to wall from x0 to x1, at z 0."""
    count = max(1, round((x1 - x0) / 5.25))
    rng = np.random.default_rng(seed)
    widths = rng.uniform(0.94, 1.06, count)
    widths = widths * (x1 - x0) / widths.sum()
    x = x0
    for i, wide in enumerate(widths):
        k = first + i
        ends = [s for s, last in ((-1, 0), (1, count - 1)) if i == last]
        shop = dict(shops).get(i)
        with b.both(walls, kit, x + wide / 2, 0.0, 0.0):
            door_x = house(walls, kit, float(wide), seed + i, "plain" if shop else KINDS[k % len(KINDS)],
                           LOOKS[k * 3 % len(LOOKS)], side=1 if k % 2 else -1, shop=shop, near=near, flat=flat,
                           density=density, shutter=SHUTTERS[k % len(SHUTTERS)], ends=ends, hidden=hidden,
                           stripes=k % 7 == 2, rose=k % 5 == 1 and not flat)
            if gardens and not shop:
                garden(walls, kit, float(wide), door_x, seed + i, near=near, look=LOOKS[k * 3 % len(LOOKS)],
                       edge=1 in ends)
        x += wide
