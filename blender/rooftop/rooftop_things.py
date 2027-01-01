# SPDX-License-Identifier: GPL-2.0-or-later
"""What a flat roof needs to work: upstand and rail, ducts, fans, air
conditioners, skylights, the hut over the lift, a water tank, aerials, panels
that turn sun into current. Imported by rooftop_gathered.py."""
import math

import numpy as np

import buildings as b
import junk
import market_houses as houses
import quay
import rooftop_plan as p

ZINC, PALE, DARK = (0.74, 0.77, 0.78), (0.88, 0.88, 0.85), (0.3, 0.32, 0.34)
CONCRETE = (0.82, 0.8, 0.76)
RUBBER = (0.3, 0.31, 0.32)
## The faces of a block whose corners are counted around its foot, then
## around its top.
BLOCK = [(0, 1, 2, 3), (7, 6, 5, 4), (3, 2, 6, 7), (1, 0, 4, 5), (2, 1, 5, 6), (0, 3, 7, 4)]


def rail(kit, q, r, y, high, gap=1.75, tone=(0.5, 0.53, 0.55), rows=3, thick=0.02):
    """Posts and tubes from q to r, both (x, z)."""
    q, r = np.asarray(q, dtype=float), np.asarray(r, dtype=float)
    count = max(1, round(np.linalg.norm(r - q) / gap))
    kit.use("steel", tone)
    for i in range(count + 1):
        x, z = q + (r - q) * i / count
        kit.tube([(x, y, z), (x, y + high, z)], thick * 1.15, 5, caps=False)
    for i in range(rows):
        h = y + high * (i + 1) / rows
        kit.tube([(q[0], h, q[1]), (r[0], h, r[1])], thick * (1.25 if i == rows - 1 else 0.8),
                 6 if i == rows - 1 else 4,
                 caps=False)


def upstand(kit):
    """The low wall around the roof under its cover of zinc, the felt that
    runs up it, and the rail."""
    X, far, near, t, h = p.ROOF_X, p.ROOF_FAR, p.ROOF_NEAR, p.THICK, p.UPSTAND
    with kit.light(6.0):
        kit.use("plaster", CONCRETE)
        for low, top in (((-X, -0.7, far), (X, h, far + t)), ((-X, -0.7, near - t), (X, h, near)),
                         ((-X, -0.7, far + t), (-X + t, h, near - t)), ((X - t, -0.7, far + t), (X, h, near - t))):
            kit.box(low, top, 0.0)
    kit.density = 0.0
    # Felt turned up at its foot.
    kit.use("plaster", (0.42, 0.43, 0.46))
    w = 0.1
    a, c, e, f = -X + t, X - t, far + t, near - t
    for q, r, n in (((a, e), (c, e), (0, 1)), ((c, f), (a, f), (0, -1)), ((a, f), (a, e), (1, 0)),
                    ((c, e), (c, f), (-1, 0))):
        kit.surface([[(s[0] + n[0] * o, y, s[1] + n[1] * o) for s in (q, r)] for y, o in ((0.0, w), (0.24, 0.02))])
    # Sheets of zinc on top, each a little over the next.
    for x0, x1, z0, z1, along in ((-X, X, far, far + t, 0), (-X, X, near - t, near, 0),
                                  (-X, -X + t, far + t, near - t, 1),
                                  (X - t, X, far + t, near - t, 1)):
        long = (x1 - x0) if along == 0 else (z1 - z0)
        count = round(long / 3.1)
        for i in range(count):
            u, v = long * i / count, long * (i + 1) / count - 0.012
            low, top = ((x0 + u, h, z0 - 0.05), (x0 + v, h + 0.045, z1 + 0.05)) if along == 0 else \
                ((x0 - 0.05, h, z0 + u), (x1 + 0.05, h + 0.045, z0 + v))
            kit.use("steel", ZINC).shade(0.05)
            kit.box(low, top, 0.0)
    m = t / 2
    for q, r in (((-X + m, far + m), (X - m, far + m)), ((X - m, far + m), (X - m, near - m)),
                 ((X - m, near - m), (-X + m, near - m)), ((-X + m, near - m), (-X + m, far + m))):
        rail(kit, q, r, h + 0.04, p.RAIL - h - 0.04)


# --- air --------------------------------------------------------------------------------------

def duct(kit, points, size=0.5, tone=ZINC, feet=True):
    """A square pipe of sheet metal along x, y or z with a flange every metre
    or so, on feet."""
    points = [np.asarray(q, dtype=float) for q in points]
    half = size / 2
    for q, r in zip(points, points[1:]):
        low, top = np.minimum(q, r) - half, np.maximum(q, r) + half
        kit.use("steel", tone).shade(0.04)
        kit.box(low, top, 0.0)
        axis = int(np.argmax(np.abs(r - q)))
        long = abs(r - q)[axis]
        count = max(1, round(long / 1.3))
        for i in range(count + 1):
            at = q + (r - q) * i / count
            a, c = at - half - 0.03, at + half + 0.03
            a[axis], c[axis] = at[axis] - 0.02, at[axis] + 0.02
            kit.use("steel", tuple(k * 0.9 for k in tone))
            kit.box(a, c, 0.0)
        if feet and axis != 1:
            kit.use("steel", DARK)
            for i in range(0, count + 1, 2):
                at = q + (r - q) * (i + 0.5) / (count + 1)
                if at[1] - half > 0.1:
                    side = np.array([0.0, 0.0, half]) if axis == 0 else np.array([half, 0.0, 0.0])
                    for s in (-1, 1):
                        x, _, z = at + side * s
                        kit.box((x - 0.025, 0.0, z - 0.025), (x + 0.025, at[1] - half, z + 0.025), 0.0, 1)


def fan(kit, r=0.55, high=0.95):
    """A large fan under a hood like a mushroom."""
    kit.density = 0.0
    kit.use("plaster", (0.5, 0.51, 0.53))
    kit.box((-r * 0.95, 0.0, -r * 0.95), (r * 0.95, 0.3, r * 0.95), 0.03, 0)
    kit.use("steel", ZINC)
    kit.turned([(r * 0.72, 0.28), (r * 0.72, high * 0.62)], 14)
    kit.use("steel", (0.84, 0.86, 0.85))
    kit.turned([(r * 0.7, high * 0.6), (r * 1.12, high * 0.58), (r * 1.14, high * 0.66), (r * 0.95, high * 0.85),
                (r * 0.5, high * 0.98), (0.0, high)], 16)
    kit.use("steel", DARK)
    kit.turned([(0.05, high * 0.98), (0.05, high * 1.06), (0.0, high * 1.07)], 6)


def cowl(kit, r=0.24, high=1.1):
    """A pipe with a hat that turns in the wind: a ball of bent blades."""
    kit.density = 0.0
    kit.use("plaster", (0.45, 0.46, 0.48))
    kit.turned([(r * 2.0, 0.0), (r * 1.2, 0.18), (r * 1.02, 0.2)], 10)
    kit.use("steel", ZINC)
    kit.turned([(r, 0.1), (r, high - r * 1.5)], 10)
    y = high - r * 0.3
    for i in range(12):
        a0 = i / 12 * 2 * math.pi
        kit.use("steel", (0.86, 0.88, 0.87) if i % 2 else (0.68, 0.71, 0.72))
        rows = []
        for t in np.linspace(-0.92, 0.95, 5):
            k = math.sqrt(1 - t * t) * r * 1.5
            turn = t * 0.5
            rows.append([(math.sin(a0 + d + turn) * k * w, y + t * r * 1.3, math.cos(a0 + d + turn) * k * w)
                         for d, w in ((0.0, 0.86), (0.53, 1.0))])
        kit.surface(rows)
    kit.use("steel", ZINC)
    kit.turned([(r * 0.5, y + r * 1.22), (0.0, y + r * 1.4)], 8)


def _grille(kit, r, z):
    """The round grille of a fan, looking along z."""
    with kit.at(0.0, 0.0, z, tilt=90):
        kit.use("plain", (0.12, 0.13, 0.14))
        kit.disc(r, 0.0, 14)
        kit.use("steel", (0.66, 0.68, 0.68))
        for k in (1.0, 0.66, 0.33):
            kit.turned([(r * k + 0.012, 0.0), (r * k + 0.008, 0.03), (r * k - 0.012, 0.03)], 14)
        for i in range(6):
            a = i * math.pi / 6
            x, y = math.cos(a) * r, math.sin(a) * r
            kit.tube([(-x, 0.03, -y), (x, 0.03, y)], 0.007, 3, caps=False)


def condenser(kit, wide=0.95, high=0.78, deep=0.36, two=False, pipe=0.0):
    """An air conditioner with one fan or two, on rails. `pipe` metres of its
    white pipes run away to the back."""
    kit.density = 0.0
    high *= 1.75 if two else 1.0
    kit.use("steel", DARK)
    for x in (-wide * 0.36, wide * 0.36):
        kit.box((x - 0.03, 0.0, -deep * 0.8), (x + 0.03, 0.1, deep * 0.8), 0.0, 2)
    kit.use("plain", PALE).shade(0.05)
    kit.box((-wide / 2, 0.1, -deep / 2), (wide / 2, 0.1 + high, deep / 2), 0.018, 0)
    for i in range(2 if two else 1):
        with kit.at(-wide * 0.14, 0.1 + high * ((0.27 + 0.46 * i) if two else 0.5), deep / 2 + 0.002):
            _grille(kit, 0.29, 0.0)
    kit.use("plain", (0.7, 0.71, 0.7))
    for i in range(5):
        y = 0.22 + i * high * 0.15
        kit.box((wide * 0.31, y, deep / 2), (wide * 0.45, y + 0.025, deep / 2 + 0.008), 0.0, 0)
    if pipe > 0.0:
        for k, (x, tone) in enumerate(((wide / 2 + 0.03, PALE), (wide / 2 + 0.11, DARK))):
            kit.use("plain", tone)
            kit.tube([(wide / 2 - 0.04, 0.3 + k * 0.1, 0.0), (x, 0.3 + k * 0.1, 0.0), (x, 0.08, -0.06),
                      (x, 0.05, -pipe)], 0.028, 6)


def plant(kit, wide=2.7, high=1.45, deep=1.5):
    """A large machine for the air of the whole house, two fans on its back."""
    kit.density = 0.0
    kit.use("steel", DARK)
    for z in (-deep * 0.36, deep * 0.36):
        kit.box((-wide / 2 - 0.1, 0.0, z - 0.05), (wide / 2 + 0.1, 0.16, z + 0.05), 0.0, 0)
    kit.use("steel", (0.82, 0.84, 0.83))
    kit.box((-wide / 2, 0.16, -deep / 2), (wide / 2, high, deep / 2), 0.02, 0)
    for s in (-1, 1):
        with kit.at(s * wide * 0.25, high, 0.0):
            kit.use("steel", ZINC)
            kit.turned([(0.52, 0.0), (0.52, 0.2), (0.47, 0.2), (0.46, 0.08)], 16)
            kit.use("plain", (0.12, 0.13, 0.14))
            kit.disc(0.47, 0.07, 14)
            kit.use("steel", (0.6, 0.62, 0.62))
            for i in range(4):
                a = i * math.pi / 4 + 0.2
                kit.tube([(-math.cos(a) * 0.48, 0.2, -math.sin(a) * 0.48),
                          (math.cos(a) * 0.48, 0.2, math.sin(a) * 0.48)],
                         0.01, 3, caps=False)
    # Slats before the coil, a door with two hinges.
    kit.use("plain", (0.2, 0.22, 0.23))
    houses._flat(kit, -wide * 0.46, 0.36, wide * 0.1, high - 0.16, deep / 2 + 0.004)
    kit.use("steel", (0.72, 0.74, 0.73))
    for y in np.arange(0.4, high - 0.2, 0.095):
        kit.add([(-wide * 0.46, y, deep / 2 + 0.01), (wide * 0.1, y, deep / 2 + 0.01),
                 (wide * 0.1, y + 0.055, deep / 2 + 0.035),
                 (-wide * 0.46, y + 0.055, deep / 2 + 0.035)], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 0.06), (0, 0.06)])
    kit.use("steel", (0.76, 0.79, 0.78))
    kit.box((wide * 0.16, 0.3, deep / 2), (wide * 0.45, high - 0.12, deep / 2 + 0.018), 0.0, 1)
    kit.use("steel", DARK)
    kit.box((wide * 0.18, 0.84, deep / 2 + 0.018), (wide * 0.2, 1.0, deep / 2 + 0.05), 0.0, 1)


def pipes(kit, path, lanes=3, gap=0.13, r=0.035):
    """Pipes side by side along a path over the roof, on blocks."""
    path = np.asarray(path, dtype=float)
    tones = [PALE, (0.62, 0.4, 0.3), ZINC, (0.42, 0.5, 0.46)]
    for i in range(lanes):
        o = (i - (lanes - 1) / 2) * gap
        way = []
        for k, q in enumerate(path):
            before = path[max(k - 1, 0)]
            after = path[min(k + 1, len(path) - 1)]
            sides = []
            for d in (q - before, after - q):
                long = math.hypot(d[0], d[2])
                if long > 1e-6:
                    sides.append(np.array([-d[2], 0.0, d[0]]) / long)
            # Mitred where the path turns.
            mitre = sum(sides) / (1.0 + float(sides[0] @ sides[1])) if len(sides) == 2 else sides[0]
            way.append(q + mitre * o)
        kit.use("plain", tones[i % 4]).shade(0.05)
        kit.tube(way, r * (1.0 if i % 2 == 0 else 0.75), 6)
    for q, s in zip(path, path[1:]):
        long = np.linalg.norm(s - q)
        for k in range(max(1, round(long / 2.2))):
            x, y, z = q + (s - q) * (k + 0.5) / max(1, round(long / 2.2))
            kit.use("concrete", (0.66, 0.64, 0.6)).shade(0.08)
            w = lanes * gap / 2 + 0.06
            box = ((x - 0.07, 0.0, z - w), (x + 0.07, y - r, z + w)) if abs(s[0] - q[0]) > abs(s[2] - q[2]) else \
                ((x - w, 0.0, z - 0.07), (x + w, y - r, z + 0.07))
            kit.box(*box, 0.0)


def skylight(kit, long=2.8, wide=1.3, high=0.34, rise=0.42, bays=4):
    """A lantern of glass over the stairs: it glows when there is light
    below."""
    kit.density = 0.0
    kit.use("plaster", (0.47, 0.48, 0.5))
    kit.box((-long / 2, 0.0, -wide / 2), (long / 2, high - 0.05, wide / 2), 0.0, 0)
    kit.use("steel", (0.9, 0.9, 0.87))
    kit.box((-long / 2 - 0.05, high - 0.06, -wide / 2 - 0.05), (long / 2 + 0.05, high, wide / 2 + 0.05), 0.0, 0)
    hip = wide * 0.42
    top = high + rise
    e, f, g = long / 2, wide / 2, long / 2 - hip
    for i in range(bays):
        u, v = -1 + 2 * i / bays, -1 + 2 * (i + 1) / bays
        for s in (-1, 1):
            ring = [(u * e, high, s * f), (v * e, high, s * f), (v * g, top, 0.0), (u * g, top, 0.0)]
            kit.use("plain", (kit.between(0.1, 0.5), kit.between(0.1, 0.62), kit.between(0.2, 1.0)), "lit")
            kit.add(ring if s > 0 else ring[::-1], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
    for s in (-1, 1):
        ring = [(s * e, high, s * f), (s * e, high, -s * f), (s * g, top, 0.0)]
        kit.use("plain", (0.2, 0.45, 0.6), "lit")
        kit.add(ring, [[0, 1, 2]], [(0, 0), (1, 0), (0.5, 1)])
    kit.use("steel", (0.92, 0.92, 0.89))
    for i in range(bays + 1):
        u = -1 + 2 * i / bays
        for s in (-1, 1):
            kit.beam((u * e, high + 0.012, s * f), (u * g, top + 0.015, 0.0), 0.045, 0.03, 0.0)
    kit.beam((-g, top + 0.02, 0.0), (g, top + 0.02, 0.0), 0.07, 0.035, 0.0)


def dome(kit, r=0.5):
    """A small round one, of milky plastic."""
    kit.density = 0.0
    kit.use("plaster", (0.47, 0.48, 0.5))
    kit.box((-r, 0.0, -r), (r, 0.2, r), 0.0, 0)
    kit.use("plain", (0.25, 0.3, 0.9), "lit")
    kit.turned([(r * 0.95, 0.2), (r * 0.9, 0.3), (r * 0.66, 0.43), (r * 0.3, 0.5), (0.0, 0.52)], 12)


def panels(kit, count=5, wide=1.02, long=1.68, tilt=24.0):
    """A row of panels that make current, leaning towards the sun."""
    kit.density = 0.0
    c, s = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
    for i in range(count):
        x = (i - count / 2) * (wide + 0.03)

        def on(u, v, out=0.0):
            return (x + u * wide, 0.14 + v * long * s + out * c, -v * long * c + out * s)

        kit.use("plain", (0.07, 0.1, 0.2)).shade(0.1)
        kit.add([on(0, 0), on(1, 0), on(1, 1), on(0, 1)], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
        kit.use("steel", (0.8, 0.82, 0.83))
        t = 0.03
        for u0, u1, v0, v1 in ((0, 1, 0, t / long), (0, 1, 1 - t / long, 1), (0, t / wide, 0, 1),
                               (1 - t / wide, 1, 0, 1)):
            kit.add([on(u0, v0, 0.012), on(u1, v0, 0.012), on(u1, v1, 0.012), on(u0, v1, 0.012)], [[0, 1, 2, 3]],
                    [(0, 0), (1, 0), (1, 1), (0, 1)])
        kit.use("plain", (0.3, 0.36, 0.46))
        for u in (1 / 3, 2 / 3):
            kit.add([on(u - 0.006, 0, 0.006), on(u + 0.006, 0, 0.006), on(u + 0.006, 1, 0.006),
                     on(u - 0.006, 1, 0.006)],
                    [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
        for k in range(1, 6):
            v = k / 6
            kit.add([on(0, v - 0.004, 0.006), on(1, v - 0.004, 0.006), on(1, v + 0.004, 0.006),
                     on(0, v + 0.004, 0.006)],
                    [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
    half = count / 2 * (wide + 0.03)
    kit.use("steel", (0.55, 0.57, 0.58))
    # The back, and the triangles they lean on.
    a, d = 0.13, 0.13 + long * s
    kit.add([(-half, a, 0.0), (half, a, 0.0), (half, d, -long * c), (-half, d, -long * c)], [[3, 2, 1, 0]],
            [(0, 0), (1, 0), (1, 1), (0, 1)])
    for i in range(count + 1):
        x = (i - count / 2) * (wide + 0.03)
        kit.tube([(x, 0.05, 0.05), (x, 0.05, -long * c), (x, d - 0.03, -long * c)], 0.018, 4)
    kit.use("concrete", (0.66, 0.64, 0.6))
    for x in np.linspace(-half + 0.3, half - 0.3, max(2, count // 2 + 1)):
        kit.box((x - 0.2, 0.0, -long * c - 0.12), (x + 0.2, 0.12, -long * c + 0.12), 0.0, 0)


# --- aerials -----------------------------------------------------------------------------------

def aerial(kit, high=3.2, arms=((0.0, 7, 1.0),), boom=0.9):
    """A mast with aerials for the television: how far below the top each
    hangs, how many bars it has and how wide they are."""
    kit.density = 0.0
    kit.use("steel", (0.66, 0.68, 0.69))
    kit.tube([(0, 0, 0), (0, high, 0)], 0.024, 5)
    for i, (down, bars, wide) in enumerate(arms):
        y = high - 0.1 - down
        a = 0.5 + i * 1.3
        dx, dz = math.cos(a), math.sin(a)
        kit.tube([(-dx * boom * 0.35, y, -dz * boom * 0.35), (dx * boom, y, dz * boom)], 0.012, 4)
        for k in range(bars):
            t = -0.33 + 1.3 * k / (bars - 1)
            w = wide * (0.36 - 0.1 * k / (bars - 1))
            kit.tube([(dx * boom * t - dz * w, y + 0.014, dz * boom * t + dx * w),
                      (dx * boom * t + dz * w, y + 0.014, dz * boom * t - dx * w)], 0.0055, 3, caps=False)


def dish(kit, r=0.42, up=30.0):
    """A dish on a short pole, which looks along z and up."""
    kit.density = 0.0
    kit.use("steel", (0.62, 0.64, 0.65))
    kit.tube([(0, 0, 0), (0, 0.75, 0), (0, 0.85, 0.1)], 0.026, 6)
    with kit.at(0.0, 0.88, 0.14, tilt=90 - up):
        rows = [(0.0, 0.0), (r * 0.5, r * 0.06), (r * 0.85, r * 0.19), (r, r * 0.28)]
        kit.use("plain", PALE)
        kit.turned(rows[::-1], 16)
        kit.use("plain", (0.74, 0.74, 0.72))
        kit.turned([(k, y - 0.012) for k, y in rows], 16)
        kit.use("steel", DARK)
        kit.tube([(0.0, r * 0.25, r * 0.95), (0.0, r * 0.95, r * 0.1)], 0.012, 4)
        kit.block((0.0, r * 0.97, r * 0.05), (0.07, 0.12, 0.07), 0.0)


# --- the hut over the lift ------------------------------------------------------------------------

def hut(kit):
    """A house of its own on the roof: the stairs and the lift come out of
    it. Its front looks along z."""
    half, deep, high = p.HUT_HALF, p.HUT_DEEP, p.HUT_HIGH
    look = ("plaster", "wall", (1, 1, 1))
    door = (-0.55, 0.06, 0.45, 2.16)
    small = (1.15, 1.25, 1.85, 1.95)
    with kit.light(16.0):
        houses.wall(kit, -half, half, 0.0, high, [door, small], deep=0.16, look=look)
        for s in (-1, 1):
            with kit.at(s * half, 0.0, -deep / 2, turn=90 * s):
                houses.wall(kit, -deep / 2, deep / 2, 0.0, high, [(-0.5, 1.5, 0.5, 2.1)] if s < 0 else (), look=look)
        with kit.at(0.0, 0.0, -deep, turn=180):
            houses.wall(kit, -half, half, 0.0, high, look=look)
    with kit.at(-half, 0.0, -deep / 2, turn=-90):
        _louvres(kit, -0.5, 1.5, 0.5, 2.1)
    kit.density = 0.0
    # On the side one walks past: the fuses, cables in pipes, a hose on a hook.
    with kit.at(-half, 0.0, -deep / 2, turn=-90):
        kit.use("steel", (0.58, 0.64, 0.62))
        kit.box((-1.35, 1.05, 0.0), (-0.85, 1.75, 0.16), 0.0, 0)
        kit.box((-0.94, 1.34, 0.16), (-0.91, 1.48, 0.185), 0.0, 0)
        kit.use("plain", (0.9, 0.74, 0.3))
        houses._flat(kit, -1.2, 1.38, -1.06, 1.5, 0.175)
        kit.use("plain", (0.5, 0.52, 0.53))
        for x, low, high_ in ((-1.22, 0.1, 1.05), (-0.98, 1.75, 2.8), (-1.1, 0.1, 1.05)):
            kit.tube([(x, low, 0.04), (x, high_, 0.04)], 0.022, 5, caps=False)
        kit.use("rubber", (0.42, 0.56, 0.42))
        for k in range(3):
            r = 0.27 - k * 0.03
            ring = [(0.98 + math.sin(t) * r, 0.95 + math.cos(t) * r * 1.15, 0.05 + 0.03 * k)
                    for t in np.linspace(0.0, 2 * math.pi, 15)]
            kit.tube(ring, 0.014, 4, caps=False)
        kit.tube([(1.24, 0.95, 0.06), (1.28, 0.5, 0.06), (1.22, 0.12, 0.1), (1.3, 0.03, 0.4), (1.5, 0.03, 0.62)],
                 0.014, 4)
        kit.use("steel", (0.5, 0.52, 0.52))
        kit.box((0.94, 1.18, 0.0), (1.02, 1.24, 0.14), 0.0, 0)
    # A plinth of darker render, corner boards of zinc.
    kit.use("plaster", (0.5, 0.5, 0.52))
    for a, c in ((-half - 0.03, door[0] - 0.1), (door[2] + 0.1, half + 0.03)):
        kit.box((a, 0.0, 0.0), (c, 0.3, 0.035), 0.0, 0)
    for s in (-1, 1):
        x0, x1 = sorted((s * half, s * (half + 0.035)))
        kit.box((x0, 0.0, -deep - 0.03), (x1, 0.3, 0.035), 0.0, 2)
    # The door: steel in the paint of the ground, with a bar and a small pane.
    a, e, c, f = door
    kit.use("steel", (0.35, 0.36, 0.38))
    for q, r in (((a - 0.04, e), (a - 0.04, f + 0.08)), ((c + 0.04, e), (c + 0.04, f + 0.08)),
                 ((a, f + 0.04), (c, f + 0.04))):
        houses.lath(kit, q, r, 0.09, -0.02, 0.03)
    kit.use("steel", (0.96, 0.96, 0.96), "accent")
    kit.box((a, e, -0.12), (c, f, -0.07), 0.01, 1)
    kit.use("steel", (0.8, 0.8, 0.8), "accent")
    for y0, y1 in ((0.2, 0.95), (1.05, 1.35)):
        houses._flat(kit, a + 0.12, e + y0, c - 0.12, e + y1, -0.066)
    b.pane(kit, a + 0.2, e + 1.5, c - 0.2, e + 1.9, -0.064)
    kit.use("steel", (0.85, 0.86, 0.86))
    kit.tube([(a + 0.1, e + 1.0, -0.07), (a + 0.1, e + 1.0, -0.02), (c - 0.1, e + 1.0, -0.02),
              (c - 0.1, e + 1.0, -0.07)], 0.016, 5)
    kit.use("concrete", CONCRETE)
    kit.box((a - 0.25, 0.0, -0.05), (c + 0.25, 0.06, 0.55), 0.0, 0)
    a, e, c, f = small
    houses.window(kit, (a + c) / 2, e, c - a, f - e, -0.12, 2)
    # Its roof: a slab with a cover of zinc, over the door a small canopy.
    with kit.light(10.0):
        kit.use("plaster", (0.74, 0.73, 0.7))
        kit.box((-half - 0.22, high, -deep - 0.22), (half + 0.22, high + 0.2, 0.26), 0.0, 0)
    kit.use("steel", ZINC)
    kit.box((-half - 0.27, high + 0.2, -deep - 0.27), (half + 0.27, high + 0.25, 0.31), 0.0, 0)
    kit.use("plaster", (0.4, 0.41, 0.43))
    with kit.at(0.0, high + 0.255, 0.0):
        kit.add([(-half, 0, 0.1), (half, 0, 0.1), (half, 0, -deep), (-half, 0, -deep)], [[0, 1, 2, 3]],
                [(0, 0), (2 * half, 0), (2 * half, deep), (0, deep)])
    kit.use("steel", (0.96, 0.96, 0.96), "accent")
    kit.solid([(-0.95, 2.42, 0.0), (0.85, 2.42, 0.0), (0.85, 2.34, 0.85), (-0.95, 2.34, 0.85),
               (-0.95, 2.48, 0.0), (0.85, 2.48, 0.0), (0.85, 2.38, 0.85), (-0.95, 2.38, 0.85)],
              BLOCK, 0.0)
    with kit.at(0.85, 2.18, 0.0):
        b.wall_lamp(kit)
    # The machine of the lift lives in a box on top.
    top = high + 0.25
    with kit.at(-0.45, top, -1.9):
        with kit.light(9.0):
            for turn, w, d in ((0, 1.25, 1.15), (180, 1.25, 1.15), (90, 1.15, 1.25), (-90, 1.15, 1.25)):
                with kit.at(turn=turn), kit.at(0.0, 0.0, d):
                    houses.wall(kit, -w, w, 0.0, 1.6, look=("plaster", "wall_2", (0.95, 0.95, 0.95)))
        kit.density = 0.0
        kit.use("steel", ZINC)
        kit.box((-1.37, 1.6, -1.27), (1.37, 1.68, 1.27), 0.0, 0)
        with kit.at(0.0, 0.0, 1.15):
            _louvres(kit, -0.7, 0.55, 0.7, 1.3, 0.0)
        with kit.at(0.75, 1.68, -0.3):
            aerial(kit, 2.9, ((0.0, 8, 1.1), (0.55, 5, 1.5)))
        with kit.at(-0.8, 1.68, 0.5, turn=-25):
            dish(kit, 0.4)
    # An iron ladder up to it, a drain pipe, a box for the current.
    with kit.at(half, 0.0, -2.6, turn=90):
        kit.use("steel", (0.6, 0.62, 0.62))
        for x in (-0.21, 0.21):
            kit.tube([(x, 0.25, 0.14), (x, high + 1.1, 0.14), (x, high + 1.1, -0.3)], 0.018, 5)
        for y in np.arange(0.5, high + 0.5, 0.3):
            kit.tube([(-0.21, y, 0.14), (0.21, y, 0.14)], 0.012, 4, caps=False)
    kit.use("steel", ZINC)
    kit.tube([(-half + 0.14, high, 0.07), (-half + 0.14, 0.3, 0.07), (-half + 0.14, 0.1, 0.2)], 0.045, 7)
    with kit.at(half, 0.0, -0.9, turn=90):
        kit.use("steel", (0.62, 0.66, 0.64))
        kit.box((-0.3, 0.9, 0.0), (0.3, 1.75, 0.16), 0.01, 1)
        kit.use("plain", PALE)
        for x in (-0.18, 0.02):
            kit.tube([(x, 0.0, 0.06), (x, 0.9, 0.06)], 0.02, 5)


def _louvres(kit, x0, y0, x1, y1, z=-0.14):
    kit.density = 0.0
    kit.use("plain", (0.1, 0.11, 0.12))
    houses._flat(kit, x0, y0, x1, y1, z + 0.004)
    kit.use("steel", (0.68, 0.7, 0.7))
    for y in np.arange(y0, y1 - 0.03, 0.09):
        kit.add([(x0, y, z + 0.09), (x1, y, z + 0.09), (x1, y + 0.08, z + 0.02), (x0, y + 0.08, z + 0.02)],
                [[0, 1, 2, 3]],
                [(0, 0), (1, 0), (1, 0.1), (0, 0.1)])


# --- water ---------------------------------------------------------------------------------------

def tank(kit, r=1.45, high=2.5, legs=2.7, near=True):
    """A barrel of staves under a pointed hat, high up on a frame of steel,
    so that the water runs down to every tap by itself."""
    kit.density = 0.0
    w = r * 0.72
    steel = (0.52, 0.4, 0.34)
    sides = 24 if near else 12
    for x in (-w, w):
        for z in (-w, w):
            kit.use("concrete", CONCRETE)
            kit.box((x - 0.24, 0.0, z - 0.24), (x + 0.24, 0.16, z + 0.24), 0.02 if near else 0.0, 0)
            kit.use("steel", steel)
            kit.beam((x, 0.16, z), (x, legs, z), 0.14, 0.14, 0.0, up=(1, 0, 0))
    for turn in (0, 90, 180, 270):
        with kit.at(turn=turn):
            kit.use("steel", steel)
            for y in (legs * 0.5, legs - 0.07):
                kit.beam((-w, y, w), (w, y, w), 0.1, 0.12, 0.0)
            for y0, y1 in ((0.25, legs * 0.5), (legs * 0.5, legs - 0.1)):
                for s in (-1, 1):
                    kit.beam((-w * s, y0, w), (w * s, y1, w), 0.035, 0.035, 0.0)
    kit.use("deck", (0.6, 0.53, 0.47))
    for z in np.linspace(-r, r, 7):
        reach = math.sqrt(max(r * r * 1.1 - z * z, 0.25))
        kit.box((-reach, legs, z - 0.16), (reach, legs + 0.09, z + 0.16), 0.0, 0)
    y = legs + 0.09
    with kit.light(12.0 if near else 0.0):
        kit.use("deck", (0.72, 0.58, 0.46), size=0.8)
        # The staves stand upright: the grain runs along v.
        rows = [[(math.sin(a) * k, h, math.cos(a) * k) for a in np.linspace(0, 2 * math.pi, sides + 1)[:-1]]
                for k, h in ((r, y), (r * 1.015, y + high * 0.5), (r * 0.985, y + high))]
        kit.surface(rows, closed_u=True)
    kit.density = 0.0
    kit.use("steel", (0.36, 0.34, 0.33))
    for i in range(7):
        h = y + 0.12 + (high - 0.3) * (i / 6) ** 1.25
        kit.turned([(r * 1.0, h), (r * 1.032, h), (r * 1.032, h + 0.045), (r * 1.0, h + 0.045)], sides)
    top = y + high
    kit.use("slates", (0.82, 0.8, 0.8))
    kit.turned([(r * 0.95, top - 0.04), (r * 1.13, top - 0.05), (r * 0.06, top + r * 0.72), (0.0, top + r * 0.76)],
               12 if near else 8)
    kit.use("steel", ZINC)
    with kit.at(0.0, top + r * 0.7, 0.0):
        kit.turned([(0.12, 0.0), (0.05, 0.1), (0.05, 0.28), (0.09, 0.33), (0.0, 0.42)], 8)
    kit.use("steel", (0.58, 0.6, 0.6))
    kit.tube([(0.1, 0.0, 0.0), (0.1, legs, 0.0)], 0.085, 8)
    if not near:
        return
    with kit.at(turn=38):
        for x in (-0.19, 0.19):
            kit.tube([(x, 0.3, r * 1.16), (x, top - 0.1, r * 1.16), (x, top + 0.2, r * 0.85)], 0.016, 4)
        for h in np.arange(0.5, top - 0.1, 0.32):
            kit.tube([(-0.19, h, r * 1.16), (0.19, h, r * 1.16)], 0.011, 3, caps=False)
    with kit.at(turn=-30):
        kit.use("steel", (0.7, 0.72, 0.72))
        kit.tube([(0.0, y + 0.3, r), (0.0, y + 0.3, r + 0.2), (0.0, 0.1, r + 0.2), (0.0, 0.1, r + 0.9)], 0.035, 6)
        kit.use("steel", (0.7, 0.24, 0.2))
        with kit.at(0.0, 1.05, r + 0.26, tilt=90):
            kit.turned([(0.13, 0.0), (0.15, 0.02), (0.13, 0.04), (0.11, 0.02), (0.13, 0.0)], 12)


def lamp_post(kit, high=3.3):
    """A plain lamp: a pole with a round head that shines down."""
    kit.density = 0.0
    kit.use("concrete", CONCRETE)
    kit.box((-0.2, 0.0, -0.2), (0.2, 0.12, 0.2), 0.0, 0)
    kit.use("steel", (0.32, 0.35, 0.37))
    kit.tube([(0, 0.1, 0), (0, 0.9, 0), (0, 0.95, 0), (0, high - 0.15, 0)], [0.05, 0.05, 0.034, 0.03], 8)
    kit.turned([(0.03, high - 0.2), (0.07, high - 0.12), (0.05, high - 0.05)], 8)
    kit.use("plain", (1.0, 0.98, 0.92), "lamp")
    junk.ball_shape(kit, (0.0, high + 0.09, 0.0), (0.16, 0.16, 0.16), 12, 7)
    kit.use("steel", (0.32, 0.35, 0.37))
    kit.turned([(0.31, high + 0.13), (0.3, high + 0.16), (0.1, high + 0.25), (0.0, high + 0.27)], 12)
    kit.turned([(0.1, high + 0.2), (0.31, high + 0.13)], 12)


def string(kit, q, r, sag=0.45, bulbs=8):
    """A cable with bulbs from one point to another."""
    path = quay.hang(q, r, sag, bulbs + 2)
    kit.use("rubber", RUBBER)
    kit.tube(path, 0.008, 3, caps=False)
    for x, y, z in path[1:-1]:
        kit.use("rubber", RUBBER)
        with kit.at(x, y, z):
            kit.tube([(0, 0, 0), (0, -0.05, 0)], 0.014, 4)
            kit.use("plain", (1.0, 0.93, 0.74), "lamp")
            kit.turned([(0.0, -0.145), (0.033, -0.12), (0.036, -0.09), (0.014, -0.045)], 7)
