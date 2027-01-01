# SPDX-License-Identifier: GPL-2.0-or-later
"""What only one kind of works has: a gasworks its scrubbers, valves and large
pipes, a brickyard its kiln, its rows of drying bricks and its clay. The game
puts up one of the two. Each is modelled where it stands in the yard. Imported
by works_together.py."""
import math

import numpy as np

import buildings as b
import cargo
import works_halls
import works_plan as p
import works_things as t
from tall_kit import COPING, arched, bar, climb, hood, hung_lamp, iron_window, rail, round_
from works_inside import wheel_rim

CLAY = (0.66, 0.42, 0.3)
RAW = (0.78, 0.54, 0.4)
COAL = (0.25, 0.25, 0.27)
MAIN = (0.5, 0.54, 0.55)


def train(kit, xs, load, tips=()):
    for i, x in enumerate(xs):
        with kit.at(x, -0.005, p.TRACK, turn=180 * (i % 2)):
            t.wagon(kit, load if i not in tips else None, p.GAUGE, 38.0 if i in tips else 0.0,
                    [(0.5, 0.54, 0.54), (0.56, 0.36, 0.28), (0.44, 0.48, 0.49)][i % 3])
    kit.use("iron", (0.4, 0.38, 0.36))
    for a, c in zip(sorted(xs), sorted(xs)[1:]):
        kit.tube([(a + 0.95, 0.35, p.TRACK), ((a + c) / 2, 0.3, p.TRACK), (c - 0.95, 0.35, p.TRACK)], 0.02, 4)


# --- the gasworks ---------------------------------------------------------------------------

def valve(kit, radius=0.26, high=0.75, wheel=0.3):
    """A gate valve in a pipe along x, its middle `high` above the ground, its
    hand wheel in the paint of the ground."""
    kit.use("steel", (0.4, 0.44, 0.45))
    kit.tube([(-0.34, high, 0), (-0.26, high, 0)], radius * 1.5, 14)
    kit.tube([(0.26, high, 0), (0.34, high, 0)], radius * 1.5, 14)
    kit.box((-0.2, high - radius * 1.1, -radius * 1.1), (0.2, high + radius * 1.7, radius * 1.1), 0.06, 1)
    kit.box((-0.27, high + radius * 1.7, -radius * 1.35), (0.27, high + radius * 1.7 + 0.08, radius * 1.35), 0.0)
    for s in (-1, 1):
        bar(kit, (s * 0.14, high + radius * 1.7, 0), (s * 0.07, high + radius * 1.7 + 0.5, 0), 0.06)
    kit.use("iron", (1.0, 0.97, 0.93))
    kit.tube([(0, high, 0), (0, high + radius * 1.7 + 0.78, 0)], 0.028, 6)
    kit.use("steel", (1, 1, 1), "accent")
    with kit.at(0.0, high + radius * 1.7 + 0.56, 0.0):
        wheel_rim(kit, wheel, 0.026, 5)


def gauge(kit, x, y, z, radius=0.12):
    with kit.at(x, y, z, tilt=90):
        kit.use("iron", (1.0, 0.86, 0.5))
        kit.turned([(radius, -0.05), (radius, 0.025), (radius * 0.86, 0.025)], 14)
        kit.use("plain", (0.94, 0.93, 0.88))
        kit.disc(radius * 0.88, 0.015, 14)
    kit.use("plain", (0.15, 0.15, 0.15))
    with kit.at(x, y, z + 0.02, roll=kit.between(-60, 40)):
        kit.box((-0.008, -0.02, 0.0), (0.008, radius * 0.7, 0.006), 0.0)


def manifold(kit, x0, x1, z):
    """Two mains side by side with their valves, out of the ground at one end
    and back into it at the other."""
    for k, (dz, valves) in enumerate(((0.0, (0.28, 0.66)), (-0.95, (0.46, 0.82)))):
        a, c = x0 + 0.5 * k, x1 - 0.5 * k
        high, r = 0.72 + 0.16 * k, 0.26
        t.pipe(kit, [(a, -0.1, z + dz), (a, high, z + dz), (c, high, z + dz), (c, -0.1, z + dz)], r, MAIN, gap=1.9)
        for share in valves:
            with kit.at(a + (c - a) * share, 0.0, z + dz):
                valve(kit, r, high)
        for share in (0.14, 0.56, 0.9):
            x = a + (c - a) * share
            kit.use("concrete", (0.76, 0.74, 0.7))
            kit.box((x - 0.16, -0.03, z + dz - 0.26), (x + 0.16, high - r + 0.06, z + dz + 0.26), 0.015, 1)
        for end in (a, c):
            kit.use("iron", (0.55, 0.55, 0.53))
            with kit.at(end, 0.0, z + dz):
                kit.turned([(0.44, -0.03), (0.44, 0.07), (0.28, 0.07)], 14)
    with kit.at((x0 + x1) / 2 - 0.55, 0.72 + 0.26, z):
        kit.use("iron", (0.8, 0.78, 0.75))
        kit.tube([(0, 0, 0), (0, 0.3, 0)], 0.02, 5)
        gauge(kit, 0.0, 0.42, 0.0, 0.14)
    # A step over the mains.
    kit.use("steel", (0.5, 0.54, 0.53))
    x = x1 - 1.55
    kit.box((x - 0.45, 1.28, z - 1.35), (x + 0.45, 1.32, z + 0.4), 0.0, 2)
    for s in (0.4, -1.35):
        out = z + s + (0.55 if s > 0 else -0.55)
        for dx in (-0.45, 0.45):
            bar(kit, (x + dx, 0.0, out), (x + dx, 1.3, z + s), 0.05, 0.14)
        for i in range(4):
            u = (i + 0.5) / 4
            kit.box((x - 0.45, 1.3 * u - 0.02, out + (z + s - out) * u - 0.1),
                    (x + 0.45, 1.3 * u + 0.01, out + (z + s - out) * u + 0.1), 0.0, 0)
    for dx in (-0.43, 0.43):
        rail(kit, [(x + dx, 1.3, z + 0.38), (x + dx, 1.3, z - 1.33)], 0.9, 0.9, 0.035)


def big_pipes(kit, long=5.6, radius=0.42, rows=(3, 2)):
    """Cast mains on sleepers, one row on the other, along x."""
    kit.use("timber", t.SLEEPER)
    half = rows[0] * radius
    for x in (-long * 0.32, long * 0.32):
        kit.box((x - 0.12, 0.0, -half - 0.2), (x + 0.12, 0.14, half + 0.2), 0.01, 2)
        for s in (-1, 1):
            kit.solid([(x - 0.12, 0.14, s * (half - 0.1)), (x + 0.12, 0.14, s * (half - 0.1)),
                       (x + 0.12, 0.14, s * (half + 0.18)), (x - 0.12, 0.14, s * (half + 0.18)),
                       (x - 0.12, 0.36, s * (half + 0.18)), (x + 0.12, 0.36, s * (half + 0.18))],
                      [(3, 2, 1, 0), (2, 3, 4, 5), (0, 1, 5, 4), (1, 2, 5), (3, 0, 4)] if s > 0 else
                      [(0, 1, 2, 3), (5, 4, 3, 2), (4, 5, 1, 0), (5, 2, 1), (4, 0, 3)], 0.0)
    y = 0.14 + radius
    for j, count in enumerate(rows):
        for i in range(count):
            z = (i - (count - 1) / 2) * 2 * radius
            move = kit.between(-0.14, 0.14) + (0.1 if i % 2 else -0.1)
            tone = [(0.52, 0.55, 0.56), (0.56, 0.57, 0.56), (0.47, 0.51, 0.53)][(i + j) % 3]
            with kit.at(move, y, z, roll=90 if (i + j) % 2 else -90):
                kit.use("steel", tone)
                h, r = long / 2, radius * 0.94
                # A wide mouth at one end, as such pipes have.
                kit.turned([(r * 0.84, -h), (r, -h), (r, h - 0.34), (radius * 1.12, h - 0.28), (radius * 1.12, h),
                            (radius * 0.94, h), (radius * 0.9, h - 0.3)], 16)
                kit.use("concrete", (0.17, 0.17, 0.17))
                kit.disc(radius * 0.9, h - 0.28, 16)
                kit.disc(r * 0.85, -h + 0.01, 16, down=True)
        y += radius * 1.76


def bend(kit, radius=0.3):
    """A bend of a main, lying about."""
    kit.use("steel", (0.5, 0.52, 0.52))
    path = [(0.9 * math.sin(a) - 0.5, radius * 1.1, 0.9 * math.cos(a) - 0.5) for a in np.linspace(0, math.pi / 2, 7)]
    kit.tube(path, radius, 12, caps=False)
    for end, way in ((0, (-1, 0, 0)), (-1, (0, 0, -1))):
        at, way = np.array(path[end]), np.array(way, dtype=float)
        kit.tube([at, at + way * 0.08], radius * 1.45, 14)
        kit.use("plain", (0.06, 0.06, 0.062))
        kit.tube([at + way * 0.081, at + way * 0.083], radius * 0.9, 12)
        kit.use("steel", (0.5, 0.52, 0.52))


def scrubber(kit, high=7.4, radius=1.15, seed=0):
    """A tall vessel of riveted plates in which the gas is washed, with a
    gallery around its head."""
    kit.use("concrete", (0.75, 0.73, 0.69))
    with kit.at():
        kit.turned([(radius + 0.35, -0.05), (radius + 0.35, 0.3), (radius, 0.34)], 18)
    kit.use("steel", (0.62, 0.66, 0.65) if seed == 0 else (0.7, 0.69, 0.64))
    levels = np.linspace(0.3, high, 6)
    for low, top in zip(levels, levels[1:]):
        kit.turned([(radius, low), (radius, top - 0.09), (radius + 0.05, top - 0.09), (radius + 0.05, top),
                    (radius, top)], 20)
    kit.turned([(radius, high), (radius * 0.8, high + 0.32), (radius * 0.4, high + 0.52), (0.0, high + 0.58)], 20)
    kit.use("steel", (1, 1, 1), "accent")
    kit.turned([(radius + 0.012, levels[4] + 0.15), (radius + 0.012, levels[5] - 0.25)], 20)
    grey = (0.44, 0.48, 0.48)
    kit.use("steel", grey)
    y = levels[4] - 0.3
    ring = [round_(k * 30, radius + 0.72, y) for k in range(13)]
    kit.turned([(radius, y - 0.06), (radius + 0.75, y - 0.06), (radius + 0.75, y), (radius, y)], 12)
    rail(kit, ring, 1.0, 2.0, 0.04)
    for k in range(6):
        bar(kit, round_(k * 60, radius, y - 0.7), round_(k * 60, radius + 0.66, y - 0.08), 0.06)
    with kit.at(turn=30):
        climb(kit, (0.0, 0.3, radius + 0.25), (0.0, y + 0.9, radius + 0.25))
    with kit.at(0.0, 1.15, 0.0, turn=-16), kit.at(0.0, 0.0, radius, tilt=90):
        kit.use("iron", (0.62, 0.64, 0.63))
        kit.turned([(0.36, -0.05), (0.36, 0.08), (0.3, 0.1), (0.0, 0.11)], 14)
        kit.use("steel", (1, 1, 1), "accent")
        with kit.at(0.0, 0.14, 0.0):
            wheel_rim(kit, 0.2, 0.02, 4)


def governor(walls, kit):
    """The control house: brick under a hipped roof with a lantern of glass, a
    door in the paint of the ground, dials in its window."""
    half, deep, eave = 2.5, 3.6, 3.2
    tint = b.BRICK[2]
    walls.density = kit.density = 0.0
    door = (0.9, 0.0, 1.9, 2.6, 0.5)
    wide = (-1.9, 0.9, 0.2, 2.7, 0.4)
    arched(walls, -half, half, 0.0, eave, [wide, door], paint=tint)
    for s in (-1, 1):
        with walls.at(s * half, 0.0, -deep / 2, turn=90 * s), kit.at(s * half, 0.0, -deep / 2, turn=90 * s):
            h = (-0.7, 0.9, 0.7, 2.7, 0.4)
            arched(walls, -deep / 2, deep / 2, 0.0, eave, [h], paint=tint)
            walls.use("brick", (0.52, 0.31, 0.25))
            hood(walls, h, wide=0.2, out=0.04, parts=6)
            iron_window(kit, h, across=4, up=4, paint=(0.88, 0.87, 0.82), whole=True)
    with walls.at(0.0, 0.0, -deep, turn=180):
        b.wall(walls, -half, half, 0.0, eave, paint=tint)
    walls.use("brick", (0.52, 0.31, 0.25))
    for h in (wide, door):
        hood(walls, h, wide=0.2, out=0.04, parts=6)
    for a, c in ((-half - 0.05, 0.9), (1.9, half + 0.05)):
        walls.box((a, 0.0, -0.05), (c, 0.5, 0.07), 0.0, 0)
    for s in (-1, 1):
        walls.box((s * half - 0.2, 0.5, -0.1), (s * half + 0.07, eave, 0.07), 0.0, 1)
    walls.box((-half - 0.07, eave - 0.2, -deep), (half + 0.07, eave, 0.1), 0.0, 0)
    iron_window(kit, wide, across=5, up=4, paint=(0.88, 0.87, 0.82), whole=True)
    works_halls.small_door(kit, door)
    for i, x in enumerate((-1.4, -0.85, -0.3)):
        gauge(kit, x, 1.62, -0.1, 0.17)
    with kit.at(1.4, 2.85, 0.06):
        hung_lamp(kit, 0.5, 0.9)
    over, rise = 0.35, 1.15
    a, d = half + over, deep / 2 + over
    kit.use("slates", b.SLATE)
    with kit.at(0.0, eave, -deep / 2):
        e = [(-a, 0, d), (a, 0, d), (a, 0, -d), (-a, 0, -d)]
        r = [(-0.85, rise, 0.35), (0.85, rise, 0.35), (0.85, rise, -0.35), (-0.85, rise, -0.35)]
        for i in range(4):
            j = (i + 1) % 4
            kit.surface([[e[i], e[j]], [r[i], r[j]]])
        kit.use("timber", (0.86, 0.84, 0.78))
        for i in range(4):
            bar(kit, np.array(e[i]) + (0, -0.06, 0), np.array(e[(i + 1) % 4]) + (0, -0.06, 0), 0.05, 0.16)
        for i in range(4):
            q, s = np.array(r[i]), np.array(r[(i + 1) % 4])
            up = np.array((0.0, 0.5, 0.0))
            kit.use("plain", (0.5, 0.1, 0.4), "lit")
            kit.add([q, s, s + up, q + up], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
            kit.use("plain", (0.88, 0.87, 0.82))
            for u in np.linspace(0, 1, 5 if i % 2 == 0 else 3):
                bar(kit, q * (1 - u) + s * u, q * (1 - u) + s * u + up, 0.05)
        kit.use("slates", b.SLATE)
        k = 1.25
        for i in range(4):
            q, s = np.array(r[i]) * (k, 1, k * 1.15), np.array(r[(i + 1) % 4]) * (k, 1, k * 1.15)
            kit.surface([[q + (0, 0.48, 0), s + (0, 0.48, 0)],
                         [(q[0] * 0.6, rise + 0.85, 0), (s[0] * 0.6, rise + 0.85, 0)]])
        kit.use("iron", (0.5, 0.5, 0.48))
        kit.tube([(0, rise + 0.8, 0), (0, rise + 1.5, 0)], 0.025, 5)


def bay(kit, wide, deep, high=1.35):
    """Three walls of old sleepers, open towards positive z."""
    rows = round(high / 0.24)
    for i in range(rows):
        for a, c, grain in (((-wide / 2, -deep - 0.14), (wide / 2, -deep), 0),
                            ((-wide / 2 - 0.14, -deep), (-wide / 2, 0.0), 2),
                            ((wide / 2, -deep), (wide / 2 + 0.14, 0.0), 2)):
            kit.use("timber", t.SLEEPER).shade(0.14)
            kit.box((a[0], i * 0.24, a[1]), (c[0], i * 0.24 + 0.232, c[1]), 0.0, grain)
    kit.use("steel", (0.42, 0.44, 0.44))
    for x in (-wide / 2 - 0.18, wide / 2 + 0.18):
        for z in (-0.1, -deep * 0.5, -deep):
            kit.box((x - 0.05, 0.0, z - 0.06), (x + 0.05, high + 0.15, z + 0.06), 0.0, 1)


def receiver(kit, by="own", paint=(0.72, 0.74, 0.72)):
    """An upright vessel with a gauge, beside a door."""
    kit.use("steel", paint, by)
    for k in range(3):
        with kit.at(turn=k * 120):
            kit.box((-0.05, 0.0, 0.42), (0.05, 0.5, 0.56), 0.0, 1)
    kit.turned([(0.0, 0.3), (0.35, 0.36), (0.55, 0.52), (0.55, 2.6), (0.38, 2.82), (0.0, 2.92)], 18)
    kit.use("iron", (0.5, 0.52, 0.52))
    for y in (0.95, 2.2):
        kit.turned([(0.56, y), (0.575, y), (0.575, y + 0.07), (0.56, y + 0.07)], 18)
    kit.tube([(0, 2.9, 0), (0, 3.3, 0), (0, 3.45, -0.15), (0, 3.45, -1.2)], 0.07, 8)
    gauge(kit, 0.0, 1.75, 0.59, 0.15)


def gas(walls, kit):
    """All a gasworks has more than others."""
    walls.density = kit.density = 0.0
    manifold(kit, -15.2, -7.4, -17.3)
    with kit.at(12.2, -0.03, -17.3, turn=-1.5):
        big_pipes(kit)
    with kit.at(17.0, -0.03, -17.6, turn=-30):
        bend(kit)
    with kit.at(15.9, -0.03, -18.9, turn=100):
        bend(kit, 0.24)
    with kit.at(18.5, -0.03, -17.0, turn=12):
        cargo.pallet(kit, 0.9)
        with kit.at(0.0, 0.124, 0.0):
            valve(kit, 0.24, 0.3, 0.3)
    for x, z, turn in ((-20.6, -17.3, 3), (21.3, -17.5, -4)):
        with kit.at(x, -0.03, z, turn=turn):
            t.bottles(kit)
    train(kit, (-22.0, -20.05, -18.1, -16.15, 14.6), ("concrete", COAL), tips=(4,))
    x, z = p.TALL_SITE
    with b.both(walls, kit, x, -0.03, z):
        governor(walls, kit)
    for i, dx in enumerate((-3.9, 3.9)):
        with kit.at(x + dx, -0.03, z - 6.2, turn=20 * dx):
            scrubber(kit, seed=i)
    t.pipe(kit, [(x - 3.9, 7.5, z - 6.2), (x - 3.9, 8.1, z - 6.2), (x + 3.9, 8.1, z - 6.2), (x + 3.9, 7.5, z - 6.2)],
           0.2,
           MAIN)
    t.pipe(kit, [(x - 3.9 + 1.1, 1.9, z - 6.2), (x - 0.8, 1.9, z - 6.2), (x - 0.8, 1.9, z - 3.5)], 0.26, MAIN)
    t.pipe(kit, [(x + 3.9 - 1.1, 1.9, z - 6.2), (x + 0.9, 1.9, z - 6.2), (x + 0.9, 1.9, z - 3.5)], 0.26, MAIN)
    with kit.at(x + 5.4, -0.03, z + 2.2):
        bay(kit, 3.6, 3.0)
        with kit.at(0.0, 0.0, -1.35):
            t.heap(kit, 1.75, 1.6, 1.25, "concrete", COAL, 130, (0.08, 0.2))
    for dx in (-11.9, 6.3):
        with kit.at(dx, -0.03, p.FRONT + 0.95):
            receiver(kit)


def gas_lamps():
    x, z = p.TALL_SITE
    return [((x + 1.4, 2.95, z + 0.65), 0.4), ((x - 3.9, 6.6, z - 4.2), 0.3), ((x + 3.9, 6.6, z - 4.2), 0.3)]


# --- the brickyard --------------------------------------------------------------------------

def brick(walls, x, y, z, turn=0, tone=CLAY, long=0.24, wide=0.115, high=0.072):
    with walls.at(x, y, z, turn=turn):
        walls.use("brick", tone, size=3.0).shade(0.16)
        walls.box((-long / 2, 0.0, -wide / 2), (long / 2, high, wide / 2), 0.0, 0)


def brick_stack(walls, kit, courses=11, seed=0, tone=(0.8, 0.46, 0.33)):
    """Burnt bricks on a pallet: every course a different way round."""
    cargo.pallet(kit, 0.85)
    y, w, d = 0.124, 1.08, 0.78
    for j in range(courses):
        last = j == courses - 1
        count = 9 if j % 2 else 7
        for i in range(count):
            if last and (i * 5 + seed) % 4 == 0:
                continue
            walls.use("brick", tone, size=3.0).shade(0.14)
            move = walls.between(-0.012, 0.012)
            if j % 2:
                x = -w / 2 + (i + 0.5) * w / count
                walls.box((x - w / count / 2 + 0.004, y, -d / 2 + move), (x + w / count / 2 - 0.004, y + 0.07,
                                                                          d / 2 + move), 0.0, 2)
            else:
                z = -d / 2 + (i + 0.5) * d / count
                walls.box((-w / 2 + move, y, z - d / count / 2 + 0.004), (w / 2 + move, y + 0.07,
                                                                          z + d / count / 2 - 0.004),
                          0.0, 0)
        y += 0.075
    for i in range(3):
        brick(walls, walls.between(-0.35, 0.35), y, walls.between(-0.25, 0.25), walls.between(0, 180), tone)


def hack(walls, kit, long, courses=8):
    """A row of raw bricks set up to dry: gaps between them for the wind, a
    little roof of boards on top."""
    kit.use("timber", t.SLEEPER)
    for z in (-0.14, 0.14):
        kit.box((-long / 2, 0.0, z - 0.06), (long / 2, 0.09, z + 0.06), 0.0, 0)
    y = 0.09
    step = 0.135
    count = round(long / step)
    for j in range(courses):
        # Each brick would be a lot to draw: two or three share a box, and
        # the gaps are left where one sees them.
        group = 3
        for i in range(0, count, group):
            if walls.rng.random() < (0.3 if j == courses - 1 else 0.02):
                continue
            x = -long / 2 + i * step + (j % 2) * 0.05
            walls.use("brick", RAW, size=3.0).shade(0.1)
            walls.box((x + 0.012, y, -0.17), (x + group * step - 0.03, y + 0.086, 0.17), 0.0, 2)
        y += 0.1
    top = y + 0.2
    kit.use("timber", (0.6, 0.52, 0.42))
    posts = max(3, round(long / 2.2))
    for i in range(posts):
        x = -long / 2 + 0.1 + (long - 0.2) * i / (posts - 1)
        for z in (-0.25, 0.25):
            kit.box((x - 0.03, 0.0, z - 0.03), (x + 0.03, top - 0.06, z + 0.03), 0.0, 1)
        kit.box((x - 0.03, top - 0.12, -0.25), (x + 0.03, top - 0.05, 0.25), 0.0, 2)
    parts = max(1, round(long / 2.2))
    for i in range(parts):
        a, c = -long / 2 - 0.1 + (long + 0.2) * i / parts, -long / 2 - 0.1 + (long + 0.2) * (i + 1) / parts
        for s in (-1, 1):
            for k in range(3):
                kit.use("timber", (0.66, 0.6, 0.52)).shade(0.14)
                z0, z1 = 0.16 * k, 0.16 * (k + 1) + 0.03
                y0, y1 = top + 0.14 - z0 * 0.42, top + 0.14 - z1 * 0.42
                lift = 0.012 * (2 - k)
                kit.solid([(a, y0 + lift, s * z0), (c - 0.01, y0 + lift, s * z0), (c - 0.01, y1 + lift, s * z1),
                           (a, y1 + lift, s * z1), (a, y0 + lift + 0.02, s * z0), (c - 0.01, y0 + lift + 0.02, s * z0),
                           (c - 0.01, y1 + lift + 0.02, s * z1), (a, y1 + lift + 0.02, s * z1)],
                          [(0, 1, 2, 3)[::-1 if s < 0 else 1], (4, 5, 6, 7)[::1 if s < 0 else -1],
                           (3, 2, 6, 7)[::-1 if s < 0 else 1], (1, 0, 4, 5)[::-1 if s < 0 else 1],
                           (2, 1, 5, 6)[::-1 if s < 0 else 1], (0, 3, 7, 4)[::-1 if s < 0 else 1]], 0.0, 0)


def clay_pipes(kit, wide=7, rows=5, radius=0.13, long=0.62):
    """Drain pipes of burnt clay, their mouths towards the pitch."""
    kit.use("timber", t.SLEEPER)
    kit.box((-wide * radius - 0.1, 0.0, -0.24), (wide * radius + 0.1, 0.07, -0.14), 0.0, 0)
    kit.box((-wide * radius - 0.1, 0.0, 0.14), (wide * radius + 0.1, 0.07, 0.24), 0.0, 0)
    for s in (-1, 1):
        kit.box((s * (wide * radius + 0.06) - 0.04, 0.0, -0.2), (s * (wide * radius + 0.06) + 0.04, 0.95, -0.12), 0.0,
                1)
        kit.box((s * (wide * radius + 0.06) - 0.04, 0.0, 0.1), (s * (wide * radius + 0.06) + 0.04, 0.95, 0.18), 0.0, 1)
    for deep in (0.0, -0.72):
        for j in range(rows):
            for i in range(wide - j % 2):
                if j == rows - 1 and i % 3 == 1:
                    continue
                x = (i - (wide - j % 2 - 1) / 2) * 2 * radius
                y = 0.07 + radius + j * radius * 1.74
                with kit.at(x, y, deep + kit.between(-0.03, 0.03), tilt=90):
                    kit.use("plaster", (0.74, 0.42, 0.28)).shade(0.14)
                    r = radius * 0.97
                    kit.turned([(r, -long / 2), (r, long / 2), (r * 0.78, long / 2), (r * 0.78, long / 2 - 0.3)], 11)
                    if deep == 0.0:
                        kit.use("plain", (0.1, 0.06, 0.045))
                        kit.disc(r * 0.8, long / 2 - 0.28, 9)


def chimney_pots(kit):
    """Pots and ridge tiles set out on planks."""
    kit.use("timber", (0.66, 0.56, 0.44))
    kit.box((-1.2, 0.0, -0.2), (1.2, 0.08, 0.2), 0.0, 0)
    for i in range(7):
        x = -1.02 + i * 0.34
        with kit.at(x, 0.08, 0.02 * (i % 3)):
            kit.use("plaster", [(0.76, 0.44, 0.3), (0.84, 0.66, 0.46), (0.68, 0.36, 0.26)][i % 3])
            high = [0.55, 0.72, 0.46, 0.66][i % 4]
            kit.turned([(0.14, 0.0), (0.14, 0.05), (0.105, 0.1), (0.1, high - 0.12), (0.135, high - 0.08),
                        (0.135, high),
                        (0.095, high), (0.09, high - 0.2)], 11)
            kit.use("plain", (0.1, 0.06, 0.045))
            kit.disc(0.095, high - 0.18, 9)


def barrow(kit):
    """A barrow for bricks, without sides."""
    kit.use("timber", (0.68, 0.56, 0.42))
    for z in (-0.24, 0.24):
        bar(kit, (-1.0, 0.62, z * 1.1), (0.55, 0.3, z * 0.6), 0.05, 0.06)
        bar(kit, (-0.45, 0.5, z * 1.1), (-0.5, 0.0, z * 1.25), 0.05)
    for k in range(4):
        x = -0.5 + k * 0.24
        kit.box((x - 0.1, 0.56 - (x + 0.5) * 0.2, -0.3), (x + 0.1, 0.585 - (x + 0.5) * 0.2, 0.3), 0.0, 2)
    kit.box((0.36, 0.38, -0.3), (0.4, 0.95, 0.3), 0.0, 2)
    with kit.at(0.58, 0.22, 0.0, tilt=90):
        kit.use("iron", (0.55, 0.53, 0.5))
        wheel_rim(kit, 0.2, 0.025, 6)


def kiln(walls, kit):
    """A bottle kiln: a belly of brick bound with iron, narrow at the neck,
    fires in its mouths around the foot and a door that is bricked up for
    every burning."""
    walls.density = kit.density = 0.0
    tint = b.BRICK[0]
    sides = 30
    line = [(3.25, 0.0), (3.28, 0.9), (3.4, 2.0), (3.42, 2.9), (3.24, 3.9), (2.8, 4.9), (2.2, 5.9), (1.66, 6.9),
            (1.34, 7.8),
            (1.22, 8.7)]
    radius = lambda y: float(np.interp(y, [q[1] for q in line], [q[0] for q in line]))
    walls.use("brick", tint)
    # The mouths are cut where the sides leave them out.
    low_rows = [[round_(360.0 * (k + 0.5) / sides, radius(y), y) for k in range(sides)] for y in (0.0, 0.7, 1.35)]
    mouths = {k for k in range(sides) if k % 5 == 2}
    for lower, upper in zip(low_rows, low_rows[1:]):
        for k in range(sides):
            if k in mouths:
                continue
            j = (k + 1) % sides
            walls.surface([[lower[k], lower[j]], [upper[k], upper[j]]])
    rows = [[round_(360.0 * (k + 0.5) / sides, radius(y), y) for k in range(sides)]
            for y in (1.35, 2.0, 2.45, 2.9, 3.4, 3.9, 4.4, 4.9, 5.4, 5.9, 6.4, 6.9, 7.35, 7.8, 8.25, 8.7)]
    walls.surface(rows, closed_u=True)
    walls.use("brick", (0.6, 0.38, 0.3))
    walls.turned([(1.22, 8.7), (1.36, 8.78), (1.36, 9.0), (1.24, 9.06), (1.0, 9.06), (1.0, 8.2)], sides)
    walls.turned([(3.5, 0.0), (3.46, 0.22), (3.26, 0.22)], sides)
    # Soot at the neck.
    walls.use("brick", (0.34, 0.25, 0.22))
    walls.turned([(radius(7.9) + 0.012, 7.9), (radius(8.69) + 0.012, 8.69)], sides)
    for k in sorted(mouths):
        angle = 360.0 * (k + 1) / sides
        with b.both(walls, kit, turn=angle):
            out = 3.27
            h = (-0.36, 0.0, 0.36, 1.2, 0.34)
            arched(walls, -0.62, 0.62, 0.0, 1.5, [h], z=out + 0.28, deep=0.7, paint=(0.68, 0.4, 0.3), parts=6)
            walls.use("brick", (0.68, 0.4, 0.3))
            for s in (-1, 1):
                walls.box((s * 0.62 - 0.01, 0.0, out - 0.3), (s * 0.62 + 0.01, 1.5, out + 0.28), 0.0, 1)
            walls.use("brick", (0.9, 0.7, 0.52))
            hood(walls, h, z=out + 0.28, wide=0.16, out=0.03, parts=6)
            kit.use("concrete", COPING)
            kit.box((-0.7, 1.5, out - 0.35), (0.7, 1.58, out + 0.34), 0.0, 0)
            # Embers behind a grate.
            kit.use("plain", (1.0, 0.5, 0.2), "lamp")
            kit.add([(-0.3, 0.16, out - 0.3), (0.3, 0.16, out - 0.3), (0.3, 0.5, out - 0.34), (-0.3, 0.5, out - 0.34)],
                    [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
            kit.use("plain", (0.07, 0.05, 0.045))
            kit.add([(-0.4, 0.0, out - 0.36), (0.4, 0.0, out - 0.36), (0.4, 1.25, out - 0.36),
                     (-0.4, 1.25, out - 0.36)],
                    [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
            kit.use("iron", (0.4, 0.38, 0.36))
            for i in range(6):
                x = -0.3 + i * 0.12
                kit.box((x - 0.016, 0.08, out - 0.24), (x + 0.016, 0.72, out - 0.21), 0.0, 1)
            kit.box((-0.38, 0.7, out - 0.25), (0.38, 0.75, out - 0.2), 0.0, 0)
    # The door through which it is filled, looking towards the pitch.
    with b.both(walls, kit, turn=-12):
        out = 3.42
        h = (-0.62, 0.0, 0.62, 2.35, 0.55)
        arched(walls, -0.95, 0.95, 0.0, 2.75, [h], z=out + 0.16, deep=0.8, paint=(0.68, 0.4, 0.3), parts=8)
        walls.use("brick", (0.68, 0.4, 0.3))
        for s in (-1, 1):
            walls.box((s * 0.95 - 0.01, 0.0, out - 0.4), (s * 0.95 + 0.01, 2.75, out + 0.16), 0.0, 1)
        walls.box((-0.95, 2.74, out - 0.5), (0.95, 2.82, out + 0.2), 0.0, 0)
        walls.use("brick", (0.9, 0.7, 0.52))
        hood(walls, h, z=out + 0.16, wide=0.2, out=0.035, parts=8)
        b.dark(kit, -0.64, 0.0, 0.64, 2.36, out - 0.3)
        # Half of it bricked up, clay smeared over the joints.
        for j in range(13):
            for i in range(5):
                if j > 9 and (i * 3 + j) % 4 < j - 9:
                    continue
                walls.use("brick", (0.84, 0.66, 0.5), size=3.0).shade(0.12)
                x = -0.6 + i * 0.245 + (0.12 if j % 2 else 0.0)
                walls.box((x, j * 0.08, out - 0.16), (min(x + 0.235, 0.62), j * 0.08 + 0.072, out - 0.02), 0.0, 0)
    # Hoops of iron with their bolts.
    for y in (1.75, 2.7, 3.7, 4.75, 5.8, 6.9, 7.9):
        r = radius(y) + 0.015
        slope = (radius(y + 0.06) - radius(y - 0.06))
        kit.use("steel", (0.4, 0.33, 0.3))
        kit.turned([(r - slope / 2, y - 0.06), (r + 0.03 - slope / 2, y - 0.06), (r + 0.03 + slope / 2, y + 0.06),
                    (r + slope / 2, y + 0.06)], sides)
        with kit.at(turn=34):
            kit.box((-0.14, y - 0.05, r), (0.14, y + 0.05, r + 0.09), 0.0, 0)


def bricks(walls, kit):
    """All a brickyard has more than others."""
    walls.density = kit.density = 0.0
    for z, a, c in ((-16.5, 8.6, 19.4), (-18.3, 9.6, 20.4)):
        half = (c - a) / 2 - 0.3
        for x in (a + half / 2, c - half / 2):
            with b.both(walls, kit, x, -0.03, z):
                hack(walls, kit, half)
    for i, (x, z, turn, courses) in enumerate(((-14.9, -17.0, 3, 11), (-13.5, -17.1, -2, 11), (-12.1, -16.9, 4, 7),
                                               (-14.6, -18.5, -4, 11), (-13.1, -18.5, 2, 12), (-11.6, -18.6, 1, 10))):
        with b.both(walls, kit, x, -0.03, z, turn=turn):
            brick_stack(walls, kit, courses, i, [(0.82, 0.46, 0.32), (0.74, 0.4, 0.3), (0.88, 0.62, 0.44)][i % 3])
    with kit.at(-8.7, -0.03, -17.2, turn=-3):
        clay_pipes(kit)
    with kit.at(-20.6, -0.03, -17.3, turn=4):
        clay_pipes(kit, 9, 4)
    with kit.at(-10.3, -0.03, -17.3, turn=200):
        barrow(kit)
    for i, (x, turn) in enumerate(((-11.9, 88), (6.3, 92))):
        with b.both(walls, kit, x, -0.03, p.FRONT + 1.1, turn=turn):
            brick_stack(walls, kit, 12, i, (0.82, 0.46, 0.32))
    with kit.at(-2.2, -0.03, p.FRONT + 0.7):
        chimney_pots(kit)
    train(kit, (-22.0, -20.05, -18.1, -16.15, 14.6), ("plaster", (0.62, 0.42, 0.3)), tips=(4,))
    x, z = p.TALL_SITE
    with b.both(walls, kit, x, -0.03, z):
        kiln(walls, kit)
    with kit.at(x + 5.5, -0.03, z + 2.4):
        bay(kit, 3.2, 2.8, 1.0)
        with kit.at(0.0, 0.0, -1.2):
            t.heap(kit, 1.6, 1.5, 1.15, "plaster", (0.66, 0.44, 0.31), 70, (0.08, 0.2))
    for i, (dx, dz) in enumerate(((-5.0, 1.2), (-4.9, -0.2))):
        with b.both(walls, kit, x + dx, -0.03, z + dz, turn=86 + 5 * i):
            brick_stack(walls, kit, 9 + 2 * i, 3 + i, (0.74, 0.4, 0.3))


def brick_lamps():
    """The fires of the kiln."""
    x, z = p.TALL_SITE
    out = []
    for k in (2, 7, 12, 17, 22, 27):
        a = math.radians(360.0 * (k + 1) / 30)
        out.append(((x + math.sin(a) * 3.85, 0.45, z + math.cos(a) * 3.85), 0.16))
    return out
