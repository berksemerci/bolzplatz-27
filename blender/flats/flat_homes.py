# SPDX-License-Identifier: GPL-2.0-or-later
"""Blocks of flats of four to five storeys, wall to wall and none like its
neighbour: stucco with bay windows, brick, plain walls with balconies, under
slates, tiles or a garden on the roof. Imported by flat_gathered.py.

A house is written into two kits at once, `walls` for brick and `kit` for
everything else. It stands with the middle of its front on the origin and
faces positive z. What it is like is a dictionary, see `house`. `level` says
how much of it is made: 2 for what one sees across the street in a match, 1
for the ends of the pitch, 0 for the town further on.
"""
import math

import numpy as np

import backs
import buildings as b
import flat_life as life
import flat_shops as shops

## The height of the ground floor, and of every storey above it.
G, H = 3.9, 3.05
WHITE = (0.95, 0.93, 0.88)
CREAM = (0.9, 0.86, 0.76)
IRON = (0.3, 0.34, 0.35)
STUCCO = (0.93, 0.9, 0.84)
CLOTH = [(0.94, 0.91, 0.85), (0.88, 0.8, 0.64), (0.72, 0.77, 0.72), (0.9, 0.75, 0.68), (0.68, 0.74, 0.82),
         (0.86, 0.86, 0.84)]
SHADES = [(0.9, 0.87, 0.78), (0.72, 0.76, 0.76), (0.84, 0.78, 0.66)]


def flat(kit, x0, y0, x1, y1, z):
    """A rectangle that looks forward."""
    kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
            [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


def slab(kit, x0, y0, z0, x1, y1, z1, ends=True):
    """A block that stands out of a wall from z0 to z1; its back is not made."""
    p = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1),
         (x0, y1, z1)]
    faces = [[4, 5, 6, 7], [7, 6, 2, 3], [0, 1, 5, 4]]
    if ends:
        faces += [[0, 4, 7, 3], [5, 1, 2, 6]]
    uv = []
    for k, f in enumerate(faces):
        for i in f:
            x, y, z = p[i]
            uv.append((x, y) if k == 0 else ((x, z) if k < 3 else (z, y)))
    kit.add(p, faces, uv)


# --- windows --------------------------------------------------------------------------------

def dressing(kit, x, y, wide, high, z, rng, blinds=True):
    """What hangs behind a window or in front of it: curtains, lace, a plant on
    the sill, a roller blind half down."""
    kind = rng.random()
    a, c = x - wide / 2 + 0.05, x + wide / 2 - 0.05
    kit.use("canvas", CLOTH[int(rng.integers(len(CLOTH)))], size=0.5)
    if kind < 0.42:
        w = wide * float(rng.uniform(0.14, 0.26))
        flat(kit, a, y + 0.04, a + w, y + high - 0.05, z + 0.006)
        flat(kit, c - w, y + 0.04, c, y + high - 0.05, z + 0.006)
        if rng.random() < 0.3:
            flat(kit, a, y + high * 0.84, c, y + high - 0.05, z + 0.008)
    elif kind < 0.56:
        flat(kit, a, y + 0.04, a + wide * 0.42, y + high - 0.05, z + 0.006)
    elif kind < 0.7:
        kit.use("canvas", CLOTH[0], size=0.5)
        flat(kit, a, y + 0.04, c, y + high * float(rng.uniform(0.3, 0.5)), z + 0.006)
    elif kind < 0.84 and blinds:
        # A roller blind outside, let down a little or nearly all the way.
        down = float(rng.choice([0.22, 0.35, 0.5, 0.88]))
        kit.use("sheet", SHADES[int(rng.integers(len(SHADES)))], size=0.35)
        p = [(a - 0.05, y + high * (1 - down), z + 0.055), (c + 0.05, y + high * (1 - down), z + 0.055),
             (c + 0.05, y + high, z + 0.055), (a - 0.05, y + high, z + 0.055)]
        kit.add(p, [[0, 1, 2, 3]], [(q[1], q[0]) for q in p])
    elif kind < 0.94:
        # Something green on the sill inside.
        for k in range(2):
            px = x + (k - 0.5) * wide * 0.44 + float(rng.uniform(-0.08, 0.08))
            kit.use("moss", (0.62, 0.85, 0.6)).shade(0.15)
            r = float(rng.uniform(0.12, 0.2))
            flat(kit, px - r * 0.7, y + 0.1, px + r * 0.7, y + 0.16 + r * 1.9, z + 0.006)


def casement(kit, x, y, wide, high, z=-0.13, kind="T", paint=WHITE, by="own", deep=False, pane="lit"):
    """A window: its glass, frame and bars. `kind`: T two leaves under a
    light, 2 two leaves, 1 one leaf, 3 three leaves under a light, # many
    small panes, F a tall one to step through. `deep`: its bars stand out."""
    a, c, top = x - wide / 2, x + wide / 2, y + high
    b.pane(kit, a, y, c, top, z, pane)
    kit.use("plain", paint, by)
    t = 0.07
    bars = [(a, y, a + t, top), (c - t, y, c, top), (a + t, y, c - t, y + t), (a + t, top - t, c - t, top)]
    light = y + high * 0.7
    if kind in ("T", "3", "F"):
        light = y + high * (0.7 if kind != "F" else 0.78)
        bars.append((a + t, light - 0.035, c - t, light + 0.035))
    parts = {"T": 2, "2": 2, "1": 1, "3": 3, "#": 2, "F": 2}[kind]
    for i in range(1, parts):
        m = a + wide * i / parts
        bars.append((m - 0.04, y + t, m + 0.04, (light - 0.035) if kind in ("3", "F") else top - t))
    if kind == "#":
        for i in range(1, 4):
            m = y + high * i / 4
            bars.append((a + t, m - 0.02, c - t, m + 0.02))
    for x0, y0, x1, y1 in bars:
        if deep:
            slab(kit, x0, y0, z, x1, y1, z + 0.05)
        else:
            flat(kit, x0, y0, x1, y1, z + 0.03)


def surround(kit, x, y, wide, high, trim, floor, paint=STUCCO, by="own", level=2):
    """What frames a window in the wall: a moulding with a small roof of its
    own, or no more than a sill."""
    a, c, top = x - wide / 2, x + wide / 2, y + high
    if trim == "stucco":
        kit.use("plaster", paint, by)
        if level > 0:
            for x0, x1 in ((a - 0.15, a), (c, c + 0.15)):
                slab(kit, x0, y - 0.02, 0.0, x1, top, 0.045)
        slab(kit, a - 0.17, top, 0.0, c + 0.17, top + 0.2, 0.06)
        if floor == 1 and level > 1:
            # A gable over the windows of the best floor.
            p = [(a - 0.28, top + 0.27), (c + 0.28, top + 0.27), (x, top + 0.58)]
            pts = [(px, py, 0.0) for px, py in p] + [(px, py, 0.13) for px, py in p]
            kit.add(pts, [[3, 4, 5], [4, 1, 2, 5], [0, 3, 5, 2]], [(0, 0)] * 11)
        if level > 0:
            slab(kit, a - 0.24, top + 0.2, 0.0, c + 0.24, top + 0.28, 0.16)
    elif trim == "brick":
        kit.use("concrete", b.STONE)
        slab(kit, a - 0.1, top, 0.0, c + 0.1, top + 0.22, 0.03)
    elif trim == "band" and level > 0:
        kit.use("plaster", paint, by)
        for x0, y0, x1, y1 in ((a - 0.1, y, a, top + 0.1), (c, y, c + 0.1, top + 0.1), (a, top, c, top + 0.1)):
            slab(kit, x0, y0, 0.0, x1, y1, 0.025)
    kit.use("concrete", b.STONE)
    if y % H > 0.2 or floor == 0:
        slab(kit, a - 0.13, y - 0.1, -0.1, c + 0.13, y, 0.11)


# --- what stands out of a front ------------------------------------------------------------

def bay_window(kit, x, y0, floors, wide, out, paint, by, rng, frame=WHITE, level=2, crown="roof", trim=STUCCO,
               density=8.0):
    """A bay from `y0` over some floors, with windows on three sides, on a
    console and under a small roof or a balcony."""
    half, inner = wide / 2, wide / 2 - out * 0.62
    ring = [(-half, 0.0), (-inner, out), (inner, out), (half, 0.0)]
    sides = list(zip(ring, ring[1:]))

    def skin(low, top, grow=0.0):
        with kit.light(density):
            kit.use("plaster", paint, by)
            for a, c in sides:
                kit.surface([[(x + px * (1 + grow), y, pz * (1 + grow)) for px, pz in (a, c)] for y in (low, top)])

    def ledge(y, thick, over, tone=trim):
        kit.use("plaster", tone)
        shape = [(x - half - over, 0.0), (x - inner - over * 0.5, out + over), (x + inner + over * 0.5, out + over),
                 (x + half + over, 0.0)]
        kit.solid([(px, y, pz) for px, pz in shape] + [(px, y + thick, pz) for px, pz in shape],
                  [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], 0.0)

    with kit.light(0.0):
        # The console it stands on.
        kit.use("plaster", trim)
        rows = [[(x + px * k, y, pz * k) for px, pz in ring] for k, y in ((0.24, y0 - 0.75), (0.62, y0 - 0.42),
                                                                          (1.0, y0 - 0.12))]
        kit.surface(rows)
        ledge(y0 - 0.12, 0.16, 0.06)
    low = y0
    for f in range(floors):
        y = y0 + f * H
        skin(low + (0.04 if f == 0 else 0.0), y + 0.82)
        low = y + 2.5
        with kit.light(0.0):
            ledge(y + 0.8, 0.06, 0.05)
            for (ax, az), (cx, cz) in sides:
                long = math.hypot(cx - ax, cz - az)
                turn = -math.degrees(math.atan2(cz - az, cx - ax))
                with kit.at(x + (ax + cx) / 2, 0.0, (az + cz) / 2, turn=turn):
                    w = long - 0.26
                    kit.use("plaster", paint, by)
                    slab(kit, -long / 2, y + 0.86, -0.12, -w / 2, y + 2.5, 0.0, ends=True)
                    slab(kit, w / 2, y + 0.86, -0.12, long / 2, y + 2.5, 0.0, ends=True)
                    casement(kit, 0.0, y + 0.86, w, 1.64, -0.08, "T" if long > 1.4 else "1", frame,
                             deep=level > 1 and f == 0 and long > 1.4)
                    if level > 1:
                        dressing(kit, 0.0, y + 0.86, w, 1.64, -0.08, rng, blinds=False)
    top = y0 + floors * H - 0.1
    skin(low, top)
    with kit.light(0.0):
        ledge(top, 0.16, 0.13)
        if crown == "roof":
            kit.use("steel", (0.46, 0.52, 0.52))
            kit.surface([[(x + px * 1.08, top + 0.16, pz * 1.08) for px, pz in ring],
                         [(x + px * 0.72, top + 0.62, pz * 0.45) for px, pz in ring],
                         [(x + px * 0.66, top + 0.7, 0.0) for px, pz in ring]])
        else:
            _rails(kit, [(x + px * 1.0, pz * 1.0) for px, pz in ring], top + 0.16, "bars", IRON, "own", level)


def turret(kit, x, z, radius, y0, floors, paint, by, rng, tint, level=2):
    """A round oriel at a corner of a house, under a pointed roof. It shows
    the sides that look from -50 to 140 degrees, 90 being negative x."""
    with kit.at(x, 0.0, z):
        turns = [-50.0 + 38.0 * i for i in range(6)]
        at = lambda r, y, t: (-math.sin(math.radians(t)) * r, y, math.cos(math.radians(t)) * r)

        def skin(low, top, r0=radius, r1=radius, layer="plaster", tone=paint, who=by, dense=8.0):
            with kit.light(dense):
                kit.use(layer, tone, who)
                kit.surface([[at(r0, low, t) for t in turns[::-1]], [at(r1, top, t) for t in turns[::-1]]])

        def ledge(y, thick, over):
            skin(y, y + thick, radius + over, radius + over, tone=STUCCO, who="own", dense=0.0)
            with kit.light(0.0):
                kit.use("plaster", STUCCO)
                for up, h in ((True, y + thick), (False, y)):
                    rows = [[at(radius + over, h, t) for t in turns[::-1]],
                            [at(radius - 0.1, h, t) for t in turns[::-1]]]
                    kit.surface(rows if up else rows[::-1])

        skin(y0 - 1.15, y0 - 0.55, 0.22, radius * 0.72, tone=STUCCO, who="own", dense=0.0)
        skin(y0 - 0.55, y0 - 0.1, radius * 0.72, radius, tone=STUCCO, who="own", dense=0.0)
        ledge(y0 - 0.1, 0.16, 0.08)
        low = y0 + 0.06
        for f in range(floors):
            y = y0 + f * H
            skin(low, y + 0.82)
            low = y + 2.5
            ledge(y + 0.8, 0.06, 0.05)
            with kit.light(0.0):
                for a, c in zip(turns, turns[1:]):
                    (ax, _, az), (cx, _, cz) = at(radius, 0, c), at(radius, 0, a)
                    long = math.hypot(cx - ax, cz - az)
                    turn = -math.degrees(math.atan2(cz - az, cx - ax))
                    with kit.at((ax + cx) / 2, 0.0, (az + cz) / 2, turn=turn):
                        w = long - 0.24
                        kit.use("plaster", paint, by)
                        slab(kit, -long / 2, y + 0.86, -0.12, -w / 2, y + 2.5, 0.0)
                        slab(kit, w / 2, y + 0.86, -0.12, long / 2, y + 2.5, 0.0)
                        casement(kit, 0.0, y + 0.86, w, 1.64, -0.08, "T" if w > 0.9 else "1")
                        if level > 1:
                            dressing(kit, 0.0, y + 0.86, w, 1.64, -0.08, rng, blinds=False)
        top = y0 + floors * H + 0.1
        skin(low, top)
        ledge(top, 0.22, 0.2)
        skin(top + 0.22, top + 1.1, radius + 0.1, radius * 0.92, "slates", tint, "own", 3.0)
        skin(top + 1.1, top + 4.2, radius * 0.92, 0.06, "slates", tint, "own", 3.0)
        with kit.light(0.0), kit.at(0.0, top + 4.1, 0.0):
            kit.use("steel", (0.75, 0.66, 0.4))
            kit.turned([(0.09, 0.0), (0.05, 0.12), (0.13, 0.26), (0.05, 0.4), (0.0, 1.0)], 8)


def _rails(kit, path, y, kind, paint, by, level=2, high=1.0):
    """What one leans on at the edge of a balcony, along `path` of (x, z)."""
    path = [np.array(p, dtype=float) for p in path]
    for a, c in zip(path, path[1:]):
        long = float(np.linalg.norm(c - a))
        turn = -math.degrees(math.atan2(c[1] - a[1], c[0] - a[0]))
        with kit.at(a[0], y, a[1], turn=turn):
            if kind == "wall":
                kit.use("plaster", paint, by)
                kit.box((0.0, 0.0, -0.1), (long, high - 0.12, 0.0), 0.0, 0)
                kit.use("concrete", b.STONE)
                kit.box((-0.03, high - 0.12, -0.13), (long + 0.03, high - 0.05, 0.03), 0.0, 0)
                continue
            kit.use("steel", IRON)
            slabs = ((high - 0.04, 0.04),) if kind in ("panel", "sheet") else ((high - 0.04, 0.04), (0.07, 0.03))
            for h, t in slabs:
                kit.box((0.0, h, -0.03), (long, h + t, 0.01), 0.0, 0)
            if kind in ("panel", "sheet"):
                count = max(1, round(long / 0.85))
                for i in range(count):
                    kit.use("sheet" if kind == "sheet" else "plain", paint, by, size=0.5)
                    kit.box((long * i / count + 0.03, 0.08, -0.03), (long * (i + 1) / count - 0.03, high - 0.14, 0.0),
                            0.0,
                            1)
                kit.use("steel", IRON)
                for i in range(count + 1):
                    px = min(max(long * i / count, 0.015), long - 0.015)
                    kit.box((px - 0.015, 0.0, -0.03), (px + 0.015, high, 0.0), 0.0, 1)
                continue
            count = max(2, round(long / (0.135 if level > 1 else 0.22)))
            for i in range(count + 1):
                px = long * i / count
                kit.use("steel", IRON)
                if kind == "belly" and level > 1:
                    rows = [[(px - 0.011, h, o), (px + 0.011, h, o)] for h, o in ((0.08, 0.0), (0.3, 0.14), (0.52, 0.1),
                                                                                  (high - 0.02, 0.0))]
                    kit.surface(rows)
                    kit.surface([[(q[0], q[1], q[2] - 0.01) for q in r] for r in rows], flip=True)
                else:
                    flat(kit, px - 0.011, 0.07, px + 0.011, high - 0.02, 0.0)
                    kit.add([(px + 0.011, 0.07, -0.01), (px - 0.011, 0.07, -0.01), (px - 0.011, high - 0.02, -0.01),
                             (px + 0.011, high - 0.02, -0.01)], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])


def balcony(kit, x, y, wide, out, rail, paint, by, rng, level=2, what=(), brackets=False):
    """A slab out of the wall with something to lean on, and a life on it."""
    a, c = x - wide / 2, x + wide / 2
    with kit.light(7.0 if level > 0 else 0.0):
        kit.use("concrete", (0.86, 0.84, 0.79))
        kit.box((a, y - 0.16, 0.0), (c, y, out), 0.0, 0)
    with kit.light(0.0):
        if brackets:
            for px in (a + 0.25, c - 0.25):
                kit.use("plaster", STUCCO)
                kit.solid([(px - 0.09, y - 0.62, 0.0), (px + 0.09, y - 0.62, 0.0), (px + 0.09, y - 0.16, 0.0),
                           (px - 0.09, y - 0.16, 0.0), (px - 0.09, y - 0.5, 0.16), (px + 0.09, y - 0.5, 0.16),
                           (px + 0.09, y - 0.16, out * 0.72), (px - 0.09, y - 0.16, out * 0.72)],
                          [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], 0.0)
        _rails(kit, [(a + 0.02, 0.0), (a + 0.02, out - 0.03), (c - 0.02, out - 0.03), (c - 0.02, 0.0)], y, rail, paint,
               by, level)
        life.on_a_balcony(kit, x, y, wide, out, rng, what, level)


# --- the ground floor ----------------------------------------------------------------------

def front_door(kit, x, paint, by, level=2, high=2.95):
    """The door of a house with many flats: two leaves with glass, a light
    above, bells and letter boxes beside it, a lamp, two steps."""
    w = 0.68
    b.dark(kit, x - w, 0.0, x + w, high, -0.3)
    kit.use("plain", tuple(c * 0.9 for c in paint), by)
    for x0, y0, x1, y1 in ((x - w, 0.14, x - w + 0.09, high), (x + w - 0.09, 0.14, x + w, high),
                           (x - w + 0.09, 2.28, x + w - 0.09, 2.38), (x - w + 0.09, high - 0.09, x + w - 0.09, high)):
        slab(kit, x0, y0, -0.28, x1, y1, -0.16)
    b.pane(kit, x - w + 0.09, 2.38, x + w - 0.09, high - 0.09, -0.24)
    for s in (-1, 1):
        x0, x1 = sorted((x + s * 0.01, x + s * (w - 0.09)))
        kit.use("plain", paint, by)
        slab(kit, x0, 0.14, -0.28, x1, 2.28, -0.22)
        b.pane(kit, x0 + 0.12, 1.05, x1 - 0.12, 2.1, -0.21)
        kit.use("plain", tuple(c * 0.82 for c in paint), by)
        slab(kit, x0 + 0.09, 0.3, -0.22, x1 - 0.09, 0.88, -0.2)
        if level > 1:
            kit.use("steel", IRON)
            for k in range(3):
                px = x0 + 0.12 + (x1 - x0 - 0.24) * (k + 0.5) / 3
                flat(kit, px - 0.012, 1.05, px + 0.012, 2.1, -0.2)
    kit.use("plain", (0.86, 0.7, 0.36))
    slab(kit, x + 0.03, 1.0, -0.22, x + 0.07, 1.34, -0.14)
    kit.use("concrete", b.STONE)
    kit.box((x - w - 0.14, 0.0, -0.3), (x + w + 0.14, 0.07, 0.42), 0.0, 0)
    kit.box((x - w - 0.02, 0.07, -0.3), (x + w + 0.02, 0.14, 0.14), 0.0, 0)
    kit.use("plaster", STUCCO)
    for x0, x1 in ((x - w - 0.2, x - w), (x + w, x + w + 0.2)):
        slab(kit, x0, 0.0, 0.0, x1, high, 0.07)
    slab(kit, x - w - 0.26, high, 0.0, x + w + 0.26, high + 0.24, 0.1)
    slab(kit, x - w - 0.34, high + 0.24, 0.0, x + w + 0.34, high + 0.32, 0.24)
    if level > 1:
        # Bells, and a lamp that says where they are.
        kit.use("steel", (0.78, 0.78, 0.74))
        slab(kit, x + w + 0.3, 1.25, 0.0, x + w + 0.52, 1.72, 0.03)
        kit.use("plain", (0.25, 0.25, 0.25))
        for i in range(5):
            flat(kit, x + w + 0.33, 1.3 + i * 0.08, x + w + 0.45, 1.34 + i * 0.08, 0.034)
    with kit.at(x, high - 0.02, 0.1):
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        kit.turned([(0.0, -0.2), (0.09, -0.14), (0.1, -0.05), (0.05, 0.0)], 7)


def passage(kit, x, wide, high, deep):
    """An open way through the house into its yard: walls, a ceiling, the
    frame of its gate, letter boxes, a bicycle, a lamp."""
    a, c = x - wide / 2, x + wide / 2
    with kit.light(6.0):
        kit.use("plaster", (0.86, 0.82, 0.73))
        zs = np.linspace(0.0, -deep, 5)
        kit.surface([[(a, y, z) for z in zs] for y in (1.2, high)])
        kit.surface([[(c, y, z) for z in zs[::-1]] for y in (1.2, high)])
        kit.surface([[(a, high, z) for z in zs[::-1]], [(c, high, z) for z in zs[::-1]]], flip=True)
        kit.use("plaster", (0.5, 0.56, 0.53))
        kit.surface([[(a, y, z) for z in zs] for y in (0.0, 1.2)])
        kit.surface([[(c, y, z) for z in zs[::-1]] for y in (0.0, 1.2)])
    with kit.light(0.0):
        kit.use("plaster", STUCCO)
        for x0, x1 in ((a - 0.26, a), (c, c + 0.26)):
            slab(kit, x0, 0.0, 0.0, x1, high, 0.08)
        slab(kit, a - 0.32, high, 0.0, c + 0.32, high + 0.26, 0.12)
        # Stones that keep wheels off the corners.
        for s, px in ((-1, a), (1, c)):
            kit.use("concrete", (0.7, 0.68, 0.64))
            with kit.at(px - s * 0.02, 0.0, 0.14):
                kit.turned([(0.17, 0.0), (0.15, 0.3), (0.08, 0.52), (0.0, 0.58)], 7)
        kit.use("steel", (0.62, 0.66, 0.64))
        for i in range(5):
            for j in range(2):
                with kit.at(a, 1.0 + j * 0.34, -1.5 - i * 0.36, turn=90):
                    slab(kit, -0.16, 0.0, 0.0, 0.16, 0.3, 0.12)
        for z in (-2.6, -7.8):
            with kit.at(x, high, z):
                kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
                kit.turned([(0.0, -0.22), (0.13, -0.16), (0.14, -0.06), (0.06, 0.0)], 7)


# --- a front --------------------------------------------------------------------------------

def facade(walls, kit, wide, floors, rng, columns, ground, look, low=None, trim="stucco", frame=WHITE, level=2,
           density=9.0, rails=("bars", IRON, "own"), awning="stripe", hidden=False, tones=None, lives=()):
    """A whole front on the origin. `columns`: what each bay has on the upper
    floors, one letter a bay or one string a floor from the first floor up:
    w a window, d a wide one, f one to step to with a rail before it, b a
    balcony, e a bay window (made once, from the first floor), s the windows
    of a staircase, - nothing. `ground`: pairs of what the ground floor has
    and how many bays that takes: a name of flat_shops.KINDS, door, pass,
    window or wall."""
    half, count = wide / 2, len(columns if isinstance(columns, str) else columns[0])
    bay = wide / count
    top = G + (floors - 1) * H + 0.55
    layer, by, paint = look
    low = low or (layer, by, tuple(p * 0.86 for p in paint))
    holes, made = [], []
    for f in range(1, floors):
        row = columns if isinstance(columns, str) else columns[min(f - 1, len(columns) - 1)]
        y = G + (f - 1) * H
        for i, what in enumerate(row):
            x = -half + (i + 0.5) * bay
            box = {"w": (1.2, 0.86, 1.62, "T"), "d": (min(2.0, bay - 0.5), 0.86, 1.5, "3"), "f": (1.2, 0.14, 2.34, "F"),
                   "b": (min(1.9, bay - 0.5), 0.1, 2.3, "3"), "s": (0.95, 1.7, 1.9, "#"),
                   "1": (0.72, 1.1, 1.3, "1")}.get(what)
            if box is None:
                continue
            w, up, h, kind = box
            if what == "s" and f == floors - 1:
                h = 1.2
            holes.append((x - w / 2, y + up, x + w / 2, y + up + h))
            made.append((what, f, x, y, w, y + up, h, kind))
    surface = walls if layer == "brick" else kit
    with surface.light(density):
        b.wall(surface, -half, half, 0.0 if hidden else G, top, holes, layer=layer, by=by, paint=paint, deep=0.16)
    fine = level > 1
    with kit.light(0.0):
        for what, f, x, y, w, sill, h, kind in made:
            casement(kit, x, sill, w, h, -0.13, kind, frame, deep=fine and f == 1)
            if level > 0 and (fine or rng.random() < 0.5):
                dressing(kit, x, sill, w, h, -0.13, rng, blinds=trim != "stucco")
            surround(kit, x, sill, w, h, trim if what != "b" else "", f, level=level)
            if what == "f":
                with kit.light(0.0):
                    _rails(kit, [(x - w / 2 - 0.06, 0.0), (x - w / 2 - 0.06, 0.16), (x + w / 2 + 0.06, 0.16),
                                 (x + w / 2 + 0.06, 0.0)], y + 0.06, rails[0] if rails[0] != "panel" else "bars", IRON,
                           "own", level)
                if fine and rng.random() < 0.4:
                    with kit.at(x, y + 0.82, 0.22):
                        life.flower_box(kit, w * 0.9, rng)
            elif what == "b" and level > 0:
                balcony(kit, x, y + 0.08, min(bay - 0.25, 2.9), 1.15 if trim != "stucco" else 0.95, rails[0], rails[1],
                        rails[2], rng, level, lives[(f * 5 + int(x * 3)) % len(lives)] if lives else (),
                        brackets=trim == "stucco")
            elif fine and what in "wd" and rng.random() < 0.3:
                with kit.at(x, sill, 0.13):
                    life.flower_box(kit, w * 0.94, rng)
        row = columns if isinstance(columns, str) else columns[0]
        # Bays on a house of brick are of stucco.
        skin = (STUCCO, "own") if layer == "brick" else (paint, by)
        for i, what in enumerate(row):
            if what == "e":
                rise = sum(1 for one in ([columns] * (floors - 1) if isinstance(columns, str) else columns[:floors - 1])
                           if one[i] == "e")
                bay_window(kit, -half + (i + 0.5) * bay, G + 0.1, rise, min(bay - 0.35, 2.7), 0.95, *skin, rng, frame,
                           level, "balcony" if rise < floors - 2 else "roof", density=density * 0.9)
        # Bands along the floors and the cornice.
        kit.use("plaster", STUCCO) if trim != "brick" else kit.use("concrete", b.STONE)
        if not hidden:
            slab(kit, -half, G - 0.24, 0.0, half, G - 0.02, 0.1, ends=False)
            slab(kit, -half, G - 0.02, 0.0, half, G + 0.06, 0.18, ends=False)
        if trim == "stucco":
            if level > 0:
                for f in range(2, floors):
                    slab(kit, -half, G + (f - 1) * H - 0.06, 0.0, half, G + (f - 1) * H + 0.08, 0.06, ends=False)
            slab(kit, -half, top - 0.42, 0.0, half, top - 0.16, 0.1, ends=False)
            slab(kit, -half, top - 0.16, 0.0, half, top, 0.34)
            if level > 1:
                n = round(wide / 0.55)
                for i in range(n):
                    x = -half + (i + 0.5) * wide / n
                    slab(kit, x - 0.07, top - 0.36, 0.1, x + 0.07, top - 0.16, 0.26)
        else:
            slab(kit, -half, top - 0.16, 0.0, half, top, 0.16)
    if hidden:
        return top
    _ground_floor(walls, kit, half, bay, rng, ground, low, trim, frame, level, density, awning, tones)
    return top


def _ground_floor(walls, kit, half, bay, rng, ground, low, trim, frame, level, density, awning, tones):
    layer, by, paint = low
    surface = walls if layer == "brick" else kit
    holes, rest, x = [], [], -half
    for what, span in ground:
        a, c = x, x + span * bay
        x = c
        m = (a + c) / 2
        if what in shops.KINDS:
            holes.append((a + 0.28, 0.0, c - 0.28, 3.08))
        elif what == "door":
            holes.append((m - 0.68, 0.0, m + 0.68, 2.95))
        elif what == "pass":
            holes.append((m - 1.5, 0.0, m + 1.5, 3.25))
        elif what == "window":
            holes.append((m - 0.6, 1.1, m + 0.6, 2.85))
        rest.append((what, a, c, m))
    with surface.light(density):
        b.wall(surface, -half, half, 0.0, G, holes, layer=layer, by=by, paint=paint, deep=0.3 if level > 1 else 0.16)
    with kit.light(0.0):
        for k, (what, a, c, m) in enumerate(rest):
            if what in shops.KINDS:
                tone = tones[k % len(tones)] if tones else shops.TONES[int(rng.integers(len(shops.TONES)))]
                side = -1 if k and rest[k - 1][0] == "door" else 1
                shops.shop(kit, a + 0.28, c - 0.28, what, rng, level, tone, side, awning)
            elif what == "door":
                paint_, who = shops.DOORS[int(rng.integers(len(shops.DOORS)))]
                front_door(kit, m, paint_, who, level)
            elif what == "pass":
                passage(kit, m, 3.0, 3.25, DEEP_PASS)
            elif what == "window":
                casement(kit, m, 1.1, 1.2, 1.75, -0.13, "T", frame, deep=level > 1)
                if level > 0:
                    dressing(kit, m, 1.1, 1.2, 1.75, -0.13, rng)
                surround(kit, m, 1.1, 1.2, 1.75, trim if trim != "stucco" else "band", 0, level=level)
        # The foot of the wall, of stone against splashes.
        kit.use("concrete", (0.64, 0.61, 0.57))
        at = -half
        for x0, x1 in sorted((h[0], h[2]) for h in holes if h[1] < 0.5) + [(half, half)]:
            if x0 - at > 0.12:
                slab(kit, at, 0.0, -0.02, x0, 0.55, 0.05)
            at = x1


DEEP_PASS = 11.0


# --- roofs ---------------------------------------------------------------------------------

def aerial(kit, x, y, z, turn=0.0, high=2.0):
    """An aerial for television, as every roof had one."""
    kit.use("steel", (0.55, 0.57, 0.58))
    with kit.at(x, y, z, turn=turn):
        kit.tube([(0, 0, 0), (0, high, 0)], 0.022, 4)
        kit.tube([(-0.5, high * 0.9, 0), (0.55, high * 0.9, 0)], 0.014, 3)
        for i, w in enumerate((0.34, 0.3, 0.27, 0.24, 0.2)):
            px = -0.42 + i * 0.22
            kit.tube([(px, high * 0.9, -w), (px, high * 0.9, w)], 0.009, 3)


def dormer(kit, x, y, z, rng, tint, frame=WHITE, wide=1.15, level=1, round_=False):
    """A window in a steep roof, its glass at `z`."""
    kit.use("plaster", STUCCO)
    h = 1.45
    for x0, y0, x1, y1 in ((-wide / 2 - 0.16, -0.15, -wide / 2 + 0.06, h + 0.1),
                           (wide / 2 - 0.06, -0.15, wide / 2 + 0.16, h + 0.1),
                           (-wide / 2, h, wide / 2, h + 0.1), (-wide / 2, -0.15, wide / 2, 0.05)):
        slab(kit, x + x0, y + y0, z - 1.3, x + x1, y + y1, z + 0.04)
    casement(kit, x, y + 0.05, wide - 0.12, h - 0.05, z - 0.02, "2", frame)
    if level > 1:
        dressing(kit, x, y + 0.05, wide - 0.12, h - 0.05, z - 0.02, rng, blinds=False)
    kit.use("slates" if not round_ else "steel", tint if not round_ else (0.46, 0.52, 0.52))
    w, top = wide / 2 + 0.28, y + h + 0.1
    if round_:
        rows = [[(x + math.sin(a) * w, top + math.cos(a) * 0.42, pz) for a in np.linspace(-math.pi / 2, math.pi / 2, 7)]
                for pz in (z + 0.2, z - 1.5)]
        kit.surface(rows)
        kit.use("plaster", STUCCO)
        ring = [(x + math.sin(a) * (w - 0.06), top + math.cos(a) * 0.37, z + 0.04)
                for a in np.linspace(math.pi / 2, -math.pi / 2, 7)]
        kit.add(ring, [list(range(7))], [(p[0], p[1]) for p in ring])
        return
    for s in (-1, 1):
        kit.surface([[(x + s * w, top - 0.04, z + 0.2), (x + s * w, top - 0.04, z - 1.6)],
                     [(x, top + 0.5, z + 0.2), (x, top + 0.5, z - 1.9)]], flip=s < 0)
    kit.use("plaster", STUCCO)
    kit.add([(x - w + 0.08, top, z + 0.04), (x + w - 0.08, top, z + 0.04), (x, top + 0.46, z + 0.04)], [[0, 1, 2]],
            [(0, 0), (1, 0), (0.5, 0.5)])


def _roof_things(walls, kit, half, y, deep, rng, level):
    """Chimneys, vents and aerials."""
    for k in range(2 if half > 4 else 1):
        x = (half - 0.5) * (1 if k else -1)
        z = -deep * float(rng.uniform(0.32, 0.62))
        backs.chimney(walls, kit, x, z, y + float(rng.uniform(0.9, 1.5)), float(rng.uniform(0.8, 1.3)),
                      int(rng.integers(2, 5)))
    if level > 0:
        aerial(kit, float(rng.uniform(-half * 0.6, half * 0.6)), y - 0.4, -deep * 0.5, float(rng.uniform(0, 180)))


def mansard(walls, kit, half, eave, deep, tint, rng, dormers=3, level=1, round_=False):
    """A steep roof with windows in it, and a flatter one on top."""
    rise, back, ridge = 2.35, 1.1, 1.15
    dense = 3.0 if level else 1.2
    with kit.light(dense):
        kit.use("slates", tint)
        kit.surface([[(-half, eave, -0.12), (half, eave, -0.12)],
                     [(-half, eave + rise, -back), (half, eave + rise, -back)]])
        kit.surface([[(half, eave, -deep), (-half, eave, -deep)], [(half, eave + rise, -deep + back),
                                                                   (-half, eave + rise, -deep + back)]])
        kit.use("slates", tuple(t * 0.94 for t in tint))
        kit.surface([[(-half, eave + rise, -back), (half, eave + rise, -back)],
                     [(-half, eave + rise + ridge, -deep / 2), (half, eave + rise + ridge, -deep / 2)]])
        kit.surface([[(half, eave + rise, -deep + back), (-half, eave + rise, -deep + back)],
                     [(half, eave + rise + ridge, -deep / 2), (-half, eave + rise + ridge, -deep / 2)]])
    outline = [(-0.1, eave), (-deep + 0.1, eave), (-deep + back, eave + rise), (-deep / 2, eave + rise + ridge),
               (-back, eave + rise)]
    with walls.light(1.5):
        for s in (-1, 1):
            walls.use("brick", b.BRICK[1])
            x = s * (half - 0.12)
            p = [(x + 0.12, y + 0.22, z) for z, y in outline] + [(x - 0.12, y + 0.22, z) for z, y in outline]
            n = len(outline)
            faces = [list(range(n)), list(range(2 * n - 1, n - 1, -1))]
            faces += [[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(n)]
            walls.solid(p, faces, 0.0, 2)
    with kit.light(0.0):
        kit.use("steel", (0.5, 0.55, 0.55))
        kit.box((-half + 0.24, eave + rise - 0.04, -back - 0.05), (half - 0.24, eave + rise + 0.07, -back + 0.1), 0.0,
                0)
        kit.tube([(-half, eave + 0.03, 0.06), (half, eave + 0.03, 0.06)], 0.07, 5)
        for i in range(dormers):
            x = (i - (dormers - 1) / 2) * (2 * half - 1.2) / dormers
            dormer(kit, x, eave + 0.42, -0.28, rng, tint, level=level, round_=round_)
        _roof_things(walls, kit, half, eave + rise + ridge * 0.6, deep, rng, level)


def saddle(walls, kit, half, eave, deep, tint, rng, rise=3.4, dormers=0, level=1):
    """A roof of tiles whose ridge runs along the street."""
    dense = 3.0 if level else 1.0
    ridge = eave + rise
    backs.slope(kit, -half - 0.02, half + 0.02, eave, ridge, 0.0, -deep / 2, paint=tint, density=dense)
    backs.slope(kit, -half - 0.02, half + 0.02, eave, ridge, -deep, -deep / 2, paint=tint, density=1.0)
    with kit.light(0.0):
        kit.use("slates", tuple(p * 0.86 for p in tint))
        kit.tube([(-half, ridge, -deep / 2), (half, ridge, -deep / 2)], 0.12, 5)
        kit.use("steel", (0.5, 0.55, 0.55))
        kit.tube([(-half, eave - 0.1, 0.34), (half, eave - 0.1, 0.34)], 0.07, 5)
        # Its ends, where no neighbour is higher.
        kit.use("plaster", (0.8, 0.74, 0.66))
        for s in (-1, 1):
            x = s * (half - 0.04)
            ring = [(x, eave, 0.0), (x, eave, -deep), (x, ridge - 0.06, -deep / 2)][::s]
            kit.add(ring, [[0, 1, 2]], [(q[2], q[1]) for q in ring])
        for i in range(dormers):
            x = (i - (dormers - 1) / 2) * (2 * half - 1.0) / dormers
            dormer(kit, x, eave + 0.45, -0.55, rng, tint, level=level)
        if not dormers:
            slope = rise / (deep / 2)
            for x in (-half * 0.45, half * 0.4):
                for z in (-1.7,):
                    y = eave + slope * -z + 0.1
                    with kit.at(x, y, z, tilt=-90 + math.degrees(math.atan(slope))):
                        kit.use("steel", (0.4, 0.43, 0.44))
                        slab(kit, -0.42, -0.55, -0.1, 0.42, 0.55, 0.03)
                        b.pane(kit, -0.35, -0.48, 0.35, 0.48, 0.035, "glass")
        _roof_things(walls, kit, half, ridge - 0.5, deep, rng, level)


def deck(walls, kit, half, top, deep, rng, level=1, garden=False, x_hut=None, hut=True, paint=STUCCO):
    """A flat roof behind a parapet, with pebbles on felt; some have a garden,
    all have a hut for the stairs."""
    with walls.light(5.0 if level else 1.0):
        walls.use("ballast" if not garden else "flags", (0.95, 0.93, 0.9))
        walls.add([(-half, top - 0.28, -0.2), (half, top - 0.28, -0.2), (half, top - 0.28, -deep),
                   (-half, top - 0.28, -deep)],
                  [[0, 1, 2, 3]], [(-half, 0.2), (half, 0.2), (half, deep), (-half, deep)],
                  [(0, 0), (2 * half, 0), (2 * half, deep - 0.2), (0, deep - 0.2)], [0], [(2 * half, deep - 0.2)])
    with kit.light(0.0):
        kit.use("plaster", paint)
        for x0, z0, x1, z1 in ((-half, -0.24, half, 0.0), (-half, -deep, half, -deep + 0.24),
                               (-half, -deep, -half + 0.24, 0.0),
                               (half - 0.24, -deep, half, 0.0)):
            kit.box((x0, top - 0.5, z0), (x1, top + 0.3, z1), 0.0)
        kit.use("steel", (0.5, 0.55, 0.55))
        kit.box((-half - 0.06, top + 0.3, -0.3), (half + 0.06, top + 0.36, 0.1), 0.0, 0)
        kit.box((-half - 0.06, top + 0.3, -deep - 0.06), (half + 0.06, top + 0.36, -deep + 0.3), 0.0, 0)
        for s in (-1, 1):
            kit.box((s * half - 0.3, top + 0.3, -deep), (s * half + 0.06 * s + 0.0, top + 0.36, 0.0), 0.0, 2)
        if hut:
            x = x_hut if x_hut is not None else float(rng.uniform(-half * 0.4, half * 0.4))
            z = -deep * 0.72
            kit.use("plaster", tuple(p * 0.95 for p in paint))
            kit.box((x - 1.5, top - 0.3, z - 1.7), (x + 1.5, top + 2.1, z + 0.9), 0.0, 1)
            kit.use("steel", (0.46, 0.5, 0.5))
            kit.box((x - 1.65, top + 2.1, z - 1.85), (x + 1.65, top + 2.24, z + 1.05), 0.0, 0)
            kit.use("plain", (0.42, 0.5, 0.47))
            slab(kit, x - 0.95, top - 0.25, z + 0.9, x - 0.1, top + 1.8, z + 0.95)
            casement(kit, x + 0.75, top + 0.6, 0.8, 0.9, z + 0.92, "2")
        if garden and level > 0:
            life.roof_garden(kit, half, top - 0.28, deep, rng, level > 1)
        else:
            for k in range(3):
                kit.use("steel", (0.62, 0.65, 0.65))
                with kit.at(float(rng.uniform(-half * 0.8, half * 0.8)), top - 0.3,
                            -deep * float(rng.uniform(0.2, 0.5))):
                    kit.turned([(0.13, 0.0), (0.13, 0.75), (0.24, 0.8), (0.1, 0.98), (0.0, 1.0)], 7)
        _roof_things(walls, kit, half, top + 0.6, deep, rng, level)


# --- a house --------------------------------------------------------------------------------

def house(walls, kit, spec, seed, level=2, density=9.0, hidden=False):
    """A house as `spec` describes it:
    wide, floors, columns, ground: see `facade`; look and low: (material, who
    paints, paint) of its walls and of the ground floor; trim: stucco, band,
    brick; frame: the paint of its windows; rails; awning: stripe, plain,
    round or none; roof: mansard, saddle or deck with `tint`, `dormers`,
    `garden`; sides: what fronts there are at its ends, {-1: (columns,
    ground)}; turret: a corner with a round oriel; deep."""
    rng = np.random.default_rng(seed)
    wide, floors, deep = spec["wide"], spec["floors"], spec.get("deep", 11.0)
    half = wide / 2
    look = spec["look"]
    more = dict(look=look, low=spec.get("low"), trim=spec.get("trim", "stucco"), frame=spec.get("frame", WHITE),
                rails=spec.get("rails", ("bars", IRON, "own")), awning=spec.get("awning", "stripe"),
                tones=spec.get("tones"), lives=spec.get("lives", life.LIVES))
    top = facade(walls, kit, wide, floors, rng, spec["columns"], spec["ground"], level=level, density=density,
                 hidden=hidden, **more)
    layer, by, paint = look
    surface = walls if layer == "brick" else kit
    for s, turn in ((1, 90), (-1, -90)):
        side = spec.get("sides", {}).get(s)
        with b.both(walls, kit, s * half, 0.0, -deep / 2, turn=turn):
            if side is not None:
                facade(walls, kit, deep, floors, rng, side[0], side[1],
                       level=min(level, side[2] if len(side) > 2 else 2),
                       density=density * 0.8, hidden=hidden, **more)
            else:
                # A wall a neighbour leans on, or leaned on once.
                with walls.light(1.5):
                    b.wall(walls, -deep / 2, deep / 2, 0.0, top, paint=(0.66, 0.5, 0.4))
    with b.both(walls, kit, 0.0, 0.0, -deep, turn=180), kit.light(0.0):
        with surface.light(1.5 if level else 0.7):
            b.wall(surface, -half, half, 0.0, top, layer=layer, by=by, paint=tuple(p * 0.95 for p in paint))
        count = max(2, round(wide / 2.8))
        for i in range(count):
            for f in range(1 if level else 2, floors):
                backs._far_window(kit, -half + (i + 0.5) * wide / count, G + (f - 1) * H + 0.9, 1.1, 1.4, False)
    roof = spec.get("roof", "mansard")
    tint = spec.get("tint", b.SLATE)
    if roof == "mansard":
        mansard(walls, kit, half, top, deep, tint, rng, spec.get("dormers", 3), level, spec.get("round", False))
    elif roof == "saddle":
        saddle(walls, kit, half, top, deep, tint, rng, dormers=spec.get("dormers", 0), level=level)
    else:
        deck(walls, kit, half, top, deep, rng, level, spec.get("garden", False), spec.get("hut"))
    if "turret" in spec:
        side = spec["turret"]
        with kit.at(scale=1.0):
            if side < 0:
                turret(kit, -half + 0.2, -0.2, 1.55, G + 0.35, floors - 1, paint, by, rng, tint, level)
    with kit.light(0.0):
        if level > 0:
            # The pipe from the gutter.
            x = half - 0.08
            kit.use("steel", (0.42, 0.45, 0.45))
            kit.tube([(x, top - 0.05, 0.3), (x, top - 0.55, 0.09), (x, 0.5, 0.09), (x, 0.12, 0.2)], 0.05, 5)
    return top


# --- a house far away ------------------------------------------------------------------------

def _pale_window(kit, x, y, wide, high, paint, door=False):
    """A window of a few flat pieces on the wall."""
    a, c = x - wide / 2, x + wide / 2
    kit.use("plain", paint)
    flat(kit, a - 0.1, y - 0.08, c + 0.1, y + high + 0.1, 0.02)
    light = y + high * 0.7
    b.pane(kit, a, light + 0.07, c, y + high, 0.03)
    if kit.rng.random() < 0.45:
        # Curtains leave less of the glass.
        kit.use("canvas", CLOTH[int(kit.rng.integers(len(CLOTH)))], size=0.5)
        flat(kit, a, y, c, light, 0.025)
        b.pane(kit, a + wide * 0.24, y, c - wide * 0.24, light, 0.03)
    else:
        b.pane(kit, a, y, x - 0.05, light, 0.03)
        b.pane(kit, x + 0.05, y, c, light, 0.03)
    if not door:
        kit.use("concrete", b.STONE)
        slab(kit, a - 0.15, y - 0.14, 0.0, c + 0.15, y - 0.04, 0.12, ends=False)


def distant(walls, kit, spec, seed, density=1.0, hidden=False):
    """A house of the next streets: as large and in the same colours, but all
    of it flat on its walls. `hidden`: nobody sees the lower half of its front."""
    rng = np.random.default_rng(seed)
    wide, floors, deep = spec["wide"], spec["floors"], spec.get("deep", 11.0)
    half, top = wide / 2, G + (floors - 1) * H + 0.55
    layer, by, paint = spec["look"]
    frame, trim = spec["frame"], spec["trim"]
    skin = (STUCCO, "own") if layer == "brick" else (paint, by)
    surface = walls if layer == "brick" else kit
    with surface.light(density):
        b.wall(surface, -half, half, 0.0, top, layer=layer, by=by, paint=paint)
        for s, turn in ((1, 90), (-1, -90)):
            side = spec["sides"].get(s)
            with b.both(walls, kit, s * half, 0.0, -deep / 2, turn=turn):
                if side is None:
                    with walls.light(density * 0.6):
                        b.wall(walls, -deep / 2, deep / 2, 0.0, top, paint=(0.66, 0.5, 0.4))
                    continue
                b.wall(surface, -deep / 2, deep / 2, 0.0, top, layer=layer, by=by, paint=paint)
                with kit.light(0.0):
                    for f in range(floors):
                        for i in range(4):
                            _pale_window(kit, -deep / 2 + (i + 0.5) * deep / 4,
                                         1.1 if f == 0 else G + (f - 1) * H + 0.86,
                                         1.15, 1.6, frame)
        with b.both(walls, kit, 0.0, 0.0, -deep, turn=180):
            b.wall(surface, -half, half, 0.0, top, layer=layer, by=by, paint=tuple(q * 0.95 for q in paint))
            with kit.light(0.0):
                count = max(2, round(wide / 2.9))
                for i in range(count):
                    for f in range(1, floors):
                        _pale_window(kit, -half + (i + 0.5) * wide / count, G + (f - 1) * H + 0.9, 1.1, 1.45, WHITE,
                                     True)
    row = spec["columns"]
    bay = wide / len(row)
    with kit.light(0.0):
        for f in range(1 if not hidden else 2, floors):
            y = G + (f - 1) * H
            for i, what in enumerate(row):
                x = -half + (i + 0.5) * bay
                tall = what in "bf"
                w = min(1.9, bay - 0.5) if what in "db" else 1.2
                _pale_window(kit, x, y + (0.14 if tall else 0.86), w, 2.3 if tall else 1.6, frame, tall)
                if what == "b":
                    kit.use("concrete", (0.86, 0.84, 0.79))
                    slab(kit, x - bay * 0.45, y - 0.08, 0.0, x + bay * 0.45, y + 0.08, 1.0)
                    kit.use("plain", *(spec["rails"][1:] if spec["rails"][0] != "bars" else (IRON, "own")))
                    slab(kit, x - bay * 0.45, y + 0.16, 0.94, x + bay * 0.45, y + 1.02, 1.0)
                elif what == "e":
                    kit.use("plaster", *skin)
                    slab(kit, x - 1.2, y + 0.05, 0.0, x + 1.2, y + H + 0.05, 0.7)
                    with kit.at(0.0, 0.0, 0.7):
                        _pale_window(kit, x, y + 0.86, 1.7, 1.6, frame, True)
        kit.use("plaster", STUCCO)
        slab(kit, -half, top - 0.3, 0.0, half, top, 0.3 if trim == "stucco" else 0.16)
        if not hidden:
            slab(kit, -half, G - 0.24, 0.0, half, G + 0.04, 0.14, ends=False)
            x = -half
            for what, span in spec["ground"]:
                m, w = x + span * bay / 2, span * bay - 0.7
                x += span * bay
                if what in shops.KINDS:
                    tone, who = shops.TONES[int(rng.integers(len(shops.TONES)))]
                    kit.use("plain", tone, who)
                    slab(kit, m - w / 2, 0.0, 0.0, m + w / 2, 3.1, 0.05)
                    b.pane(kit, m - w / 2 + 0.15, 0.6, m + w / 2 - 1.2, 2.45, 0.06)
                    b.pane(kit, m + w / 2 - 1.0, 0.2, m + w / 2 - 0.15, 2.2, 0.06)
                    kit.use("canvas", tone, who)
                    kit.surface([[(m - w / 2, 2.55, 1.1), (m + w / 2, 2.55, 1.1)],
                                 [(m - w / 2, 3.3, 0.05), (m + w / 2, 3.3, 0.05)]])
                elif what == "door":
                    kit.use("plaster", STUCCO)
                    slab(kit, m - 0.85, 0.0, 0.0, m + 0.85, 3.05, 0.06)
                    kit.use("plain", *shops.DOORS[int(rng.integers(len(shops.DOORS)))])
                    flat(kit, m - 0.62, 0.1, m + 0.62, 2.85, 0.07)
                else:
                    _pale_window(kit, m, 1.1, 1.2, 1.7, frame)
    tint = spec["tint"]
    with kit.light(density * 0.8):
        if spec["roof"] == "deck":
            kit.use("slates", (0.62, 0.62, 0.62))
            kit.add([(-half, top - 0.25, 0.0), (half, top - 0.25, 0.0), (half, top - 0.25, -deep),
                     (-half, top - 0.25, -deep)],
                    [[0, 1, 2, 3]], [(-half, 0), (half, 0), (half, deep), (-half, deep)],
                    [(0, 0), (wide, 0), (wide, deep), (0, deep)], [0], [(wide, deep)])
            high = top + 0.2
        else:
            steep = spec["roof"] == "mansard"
            line = [(0.25, top - 0.05), (-1.1, top + 2.35), (-deep / 2, top + 3.5)] if steep else \
                [(0.3, top - 0.12), (-deep / 2, top + 3.4)]
            high = line[-1][1]
            kit.use("slates", tint)
            kit.surface([[(-half, y, z), (half, y, z)] for z, y in line])
            kit.surface([[(half, y, -deep - z), (-half, y, -deep - z)] for z, y in line])
    with kit.light(0.0):
        if spec["roof"] == "deck":
            kit.use("plaster", *skin)
            for x0, z0, x1, z1 in ((-half, -0.24, half, 0.0), (-half, -deep, half, -deep + 0.24),
                                   (-half, -deep, -half + 0.24, 0.0), (half - 0.24, -deep, half, 0.0)):
                kit.box((x0, top - 0.3, z0), (x1, top + 0.3, z1), 0.0)
            x = float(rng.uniform(-half * 0.4, half * 0.4))
            kit.box((x - 1.4, top - 0.3, -deep * 0.85), (x + 1.4, top + 2.0, -deep * 0.6), 0.0, 0)
        else:
            kit.use("plaster", (0.72, 0.6, 0.5))
            for s in (-1, 1):
                x = s * (half - 0.03)
                ring = [(x, y, z) for z, y in line] + [(x, y, -deep - z) for z, y in line[-2::-1]]
                kit.add(ring[::-s], [list(range(len(ring)))], [(q[2], q[1]) for q in ring[::-s]])
            if steep:
                count = max(2, len(row) - 1)
                for i in range(count):
                    x = (i - (count - 1) / 2) * (wide - 1.2) / count
                    kit.use("plaster", STUCCO)
                    slab(kit, x - 0.65, top + 0.3, -1.4, x + 0.65, top + 1.95, -0.25)
                    with kit.at(0.0, 0.0, -0.25):
                        b.pane(kit, x - 0.45, top + 0.5, x + 0.45, top + 1.75, 0.02)
                    kit.use("slates", tint)
                    kit.surface([[(x - 0.8, top + 1.95, -0.1), (x - 0.8, top + 1.95, -1.6)],
                                 [(x, top + 2.4, -0.1), (x, top + 2.4, -1.6)]][::-1], flip=False)
                    kit.surface([[(x + 0.8, top + 1.95, -1.6), (x + 0.8, top + 1.95, -0.1)],
                                 [(x, top + 2.4, -1.6), (x, top + 2.4, -0.1)]][::-1], flip=False)
    with walls.light(0.0):
        for s in (-1, 1):
            walls.use("brick", backs.CHIMNEY)
            z = -deep * float(rng.uniform(0.35, 0.6))
            walls.box((s * (half - 0.5) - 0.5, high - 1.6, z - 0.3), (s * (half - 0.5) + 0.5, high + 0.9, z + 0.3), 0.0,
                      1)


# --- rows of them ----------------------------------------------------------------------------

LOOKS = [("plaster", "wall", (1, 1, 1)), ("plaster", "wall_2", (1, 1, 1)), ("plaster", "first", (1, 1, 1)),
         ("brick", "own", b.BRICK[2]), ("plaster", "second", (1, 1, 1)), ("plaster", "third", (1, 1, 1)),
         ("brick", "own", b.BRICK[0])]
TILES = [b.TILE, (0.94, 0.55, 0.42), b.SLATE, (0.9, 0.5, 0.4), (0.74, 0.78, 0.8)]
FRAMES = [WHITE, WHITE, (0.36, 0.46, 0.42), WHITE, (0.52, 0.38, 0.28), WHITE]
ROOFS = ["mansard", "saddle", "deck", "mansard", "saddle", "mansard", "deck"]
SHOPS = ["cup", "book", "dress", "bread", "tv", "scissors", "fruit", "wash"]


def invented(rng, k, wide, floors, shops_=True):
    """A house made up by chance, number `k` of its row."""
    count = max(3, round(wide / 2.9))
    trim = ["stucco", "band", "stucco", "brick", "band", "stucco", "brick"][k % 7]
    look = LOOKS[k % 7]
    kind = int(rng.integers(0, 4))
    if trim == "stucco":
        middle = "e" if kind == 0 else ("f" if kind == 1 else "w")
        columns = "".join("w" if i != count // 2 else middle for i in range(count))
        if kind == 2:
            columns = "b" + "w" * (count - 2) + "b"
    elif trim == "band":
        columns = "".join("b" if i % 2 == kind % 2 else "d" for i in range(count))
    else:
        columns = "".join("e" if kind < 2 and i == 0 else "w" for i in range(count))
    ground = [("door", 1), ("wall", 0)]
    left = count - 1
    while left > 0:
        span = 2 if left >= 2 and shops_ and rng.random() < 0.75 else 1
        ground.append((SHOPS[int(rng.integers(len(SHOPS)))] if span == 2 else "window", span))
        left -= span
    ground.remove(("wall", 0))
    if k % 2:
        ground.reverse()
    return dict(wide=wide, floors=floors, columns=columns, ground=ground, look=look, trim=trim,
                low=("brick", "own", b.BRICK[1]) if k % 4 == 2 and look[0] != "brick" else None,
                frame=FRAMES[int(rng.integers(len(FRAMES)))], roof=ROOFS[k % 7], dormers=count - 1,
                tint=TILES[int(rng.integers(len(TILES)))], garden=rng.random() < 0.5,
                rails=[("bars", IRON, "own"), ("panel", (1, 1, 1), "accent"), ("panel", CREAM, "own"),
                       ("wall", (1, 1, 1), look[1]), ("sheet", (0.8, 0.84, 0.84), "own")][int(rng.integers(5))],
                awning=["stripe", "plain", "round", "none"][int(rng.integers(4))])


def row(walls, kit, x0, x1, seed, level=1, density=6.0, first=0, floors=(4, 5), hidden=False, shops_=True, ends=None):
    """Houses wall to wall from x0 to x1, at z 0. `ends`: the sides of the row
    that show windows."""
    rng = np.random.default_rng(seed)
    count = max(1, round((x1 - x0) / 10.4))
    widths = rng.uniform(0.86, 1.14, count)
    widths = widths * (x1 - x0) / widths.sum()
    x = x0
    for i, wide in enumerate(widths):
        spec = invented(rng, first + i, float(wide), int(rng.integers(floors[0], floors[1] + 1)), shops_)
        spec["sides"] = {s: ("wwww", [("window", 1), ("wall", 1), ("window", 2)], 1)
                         for s, last in ((-1, 0), (1, count - 1)) if i == last and s in (ends or ())}
        with b.both(walls, kit, x + wide / 2, 0.0, 0.0):
            if level > 0:
                house(walls, kit, spec, seed * 31 + i, level, density, hidden)
            else:
                distant(walls, kit, spec, seed * 31 + i, density, hidden)
        x += wide
