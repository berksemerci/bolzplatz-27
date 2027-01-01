# SPDX-License-Identifier: GPL-2.0-or-later
"""What people keep on their balconies, sills and roofs: flowers, washing, a
bicycle, a parasol, a cat in the sun. Imported by flat_homes.py."""
import math

import afloat
import homes
import junk

TONES = [(0.86, 0.3, 0.3), (0.95, 0.93, 0.88), (0.9, 0.54, 0.64), (0.95, 0.74, 0.3), (0.62, 0.5, 0.78)]
LINEN = [(0.95, 0.94, 0.9), (0.62, 0.72, 0.82), (0.9, 0.7, 0.62), (0.94, 0.86, 0.6), (0.62, 0.74, 0.64),
         (0.82, 0.46, 0.44)]
## What there may be on a balcony; two or three of these at a time.
LIVES = [("box", "chair"), ("washing",), ("plants", "cat"), ("parasol", "box"), (), ("bicycle",), ("box", "plants"),
         ("chair", "plants"), ("washing", "box"), ("screen",), ("bird", "box"), ("crates",)]


def flower_box(kit, wide, rng, paint=(0.5, 0.36, 0.28)):
    """A box of flowers, its front at positive z."""
    kit.use("plain", paint)
    kit.box((-wide / 2, 0.0, -0.1), (wide / 2, 0.16, 0.1), 0.0, 0)
    tone = TONES[int(rng.integers(len(TONES)))]
    count = max(4, round(wide * 9))
    for i in range(count):
        x = (i + 0.5) / count * wide - wide / 2
        flower = i % 5 in (0, 2, 3)
        r = kit.between(0.06, 0.09) if flower else kit.between(0.08, 0.12)
        if flower:
            kit.use("plain", tone).shade(0.12)
        else:
            kit.use("moss", (0.9, 1.0, 0.8)).shade(0.12)
        # Some of it hangs over the edge.
        low = kit.rng.random() < 0.4
        with kit.at(x, 0.08 if low else 0.2 + kit.between(0.0, 0.08), 0.13 if low else kit.between(-0.03, 0.06),
                    turn=kit.between(0, 90)):
            kit.turned([(0.0, -r), (r, 0.0), (0.0, r * 0.9)], 4)


def plant(kit, high=0.8, paint=(0.74, 0.46, 0.33)):
    """A plant with long leaves in a pot."""
    kit.use("plaster", paint).shade(0.12)
    kit.turned([(0.0, 0.0), (0.12, 0.0), (0.17, 0.28), (0.14, 0.28), (0.0, 0.25)], 7)
    kit.use("moss", (0.8, 1.0, 0.72)).shade(0.15)
    for i in range(7):
        a, lean = i * 2.4, kit.between(0.12, 0.3)
        x, z = math.sin(a), math.cos(a)
        top = high * kit.between(0.75, 1.1)
        w = 0.05
        p = [(x * 0.03 + z * w, 0.26, z * 0.03 - x * w), (x * 0.03 - z * w, 0.26, z * 0.03 + x * w),
             (x * lean * 0.7 - z * w, top * 0.72, z * lean * 0.7 + x * w),
             (x * lean * 1.4, top, z * lean * 1.4),
             (x * lean * 0.7 + z * w, top * 0.72, z * lean * 0.7 - x * w)]
        uv = [(0, 0), (0.1, 0), (0.1, 0.5), (0.05, 0.8), (0, 0.5)]
        kit.add(p, [[0, 1, 2, 3, 4]], uv)
        kit.add(p, [[4, 3, 2, 1, 0]], uv[::-1])


def ivy(kit, path, wide=0.6, thick=34):
    """Ivy up a wall along `path`, points of x and y: leaf over leaf, closer
    in the middle than at its edges. `thick`: leaves for every metre."""
    for (ax, ay), (cx, cy) in zip(path, path[1:]):
        long = math.hypot(cx - ax, cy - ay)
        for i in range(round(long * thick)):
            t = (i + float(kit.rng.random())) / (long * thick)
            off = float(kit.rng.normal(0.0, wide * 0.4))
            x = ax + (cx - ax) * t + off * (cy - ay) / long
            y = max(ay + (cy - ay) * t - off * (cx - ax) / long, 0.1)
            r = kit.between(0.09, 0.16)
            tone = kit.between(0.55, 1.0)
            kit.use("moss", (0.62 * tone, 0.86 * tone, 0.5 * tone), size=0.7)
            with kit.at(x, y, kit.between(0.02, 0.1), roll=kit.between(-60, 60), tilt=kit.between(-40, 5),
                        turn=kit.between(-35, 35)):
                kit.add([(0.0, -r, 0.0), (r * 0.8, -r * 0.1, 0.02), (0.0, r * 0.9, 0.0), (-r * 0.8, -r * 0.1, 0.02)],
                        [[0, 1, 2, 3]], [(0, 0), (0.1, 0.1), (0, 0.2), (-0.1, 0.1)])


def line_of_washing(kit, x0, x1, y, z, rng):
    """Shirts, towels and socks between two points."""
    kit.use("plain", (0.85, 0.85, 0.8))
    kit.tube([(x0, y, z), ((x0 + x1) / 2, y - 0.05, z), (x1, y, z)], 0.006, 3)
    x = x0 + 0.1
    while x < x1 - 0.3:
        kind = rng.random()
        paint = LINEN[int(rng.integers(len(LINEN)))]
        if kind < 0.45:
            wide, long = rng.uniform(0.34, 0.6), rng.uniform(0.5, 0.85)
        elif kind < 0.8:
            wide, long = rng.uniform(0.24, 0.3), rng.uniform(0.3, 0.4)
        else:
            wide, long = 0.1, 0.26
        wide = min(wide, x1 - x - 0.05)
        kit.use("canvas", paint, size=0.6)
        blow = rng.uniform(-0.05, 0.08)
        rows = [[(x, y - long, z + blow), (x + wide, y - long, z + blow * 0.5)],
                [(x, y - 0.03, z), (x + wide, y - 0.03, z)]]
        kit.surface(rows)
        kit.surface([[(q[0], q[1], q[2] - 0.006) for q in r] for r in rows], flip=True)
        x += wide + rng.uniform(0.03, 0.12)


def chair(kit, paint=(0.9, 0.88, 0.82), by="own"):
    """A folding chair of laths, simple enough for a balcony."""
    kit.use("timber", paint, by)
    for s in (-0.2, 0.2):
        kit.beam((s, 0.0, 0.2), (s, 0.85, -0.22), 0.025, 0.035, 0.0)
        kit.beam((s, 0.0, -0.2), (s, 0.44, 0.16), 0.025, 0.035, 0.0)
    kit.box((-0.22, 0.43, -0.16), (0.22, 0.46, 0.2), 0.0, 0)
    for y in (0.6, 0.74):
        kit.box((-0.21, y, -0.19), (0.21, y + 0.08, -0.16), 0.0, 0)


def shade(kit, paint=(1, 1, 1), by="accent", radius=1.0, high=2.05):
    """A parasol of eight pieces in two tones."""
    kit.use("plain", (0.86, 0.84, 0.8))
    kit.tube([(0, 0.0, 0), (0, high + 0.05, 0)], 0.02, 4)
    for i in range(8):
        pale = i % 2
        kit.use("canvas", (0.94, 0.92, 0.86) if pale else paint, "own" if pale else by)
        ring = [(math.sin(a) * radius, high - 0.42, math.cos(a) * radius)
                for a in (i * math.pi / 4, (i + 1) * math.pi / 4)]
        drop = [(q[0], q[1] - 0.12, q[2]) for q in ring]
        kit.add([*drop, *ring, (0, high, 0)], [[0, 1, 3, 2], [2, 3, 4]],
                [(0, 0), (0.7, 0), (0.7, 0.1), (0, 0.1), (0, 0.1), (0.7, 0.1), (0.35, 1.0)])
        kit.add([*ring, (0, high - 0.01, 0)], [[2, 1, 0]], [(0.35, 1.0), (0.7, 0.1), (0, 0.1)])


def on_a_balcony(kit, x, y, wide, out, rng, what, level=2):
    """Puts what is named on a balcony whose floor is at `y`."""
    spots = [-0.34, 0.34, 0.0]
    for k, one in enumerate(what if level > 0 else ()):
        at = x + spots[k] * wide
        if one == "box":
            for s in ((-0.25, 0.25) if wide > 2.2 and level > 1 else (0.0,)):
                with kit.at(x + s * wide, y + 0.72, out + 0.1):
                    flower_box(kit, wide * (0.42 if wide > 2.2 else 0.8), rng, (0.72, 0.68, 0.6))
        elif one == "washing":
            line_of_washing(kit, x - wide * 0.45, x + wide * 0.45, y + 1.72, out - 0.12, rng)
        elif one == "plants":
            for d in (0.0, 0.34):
                with kit.at(at + (d if at < x else -d), y, out - 0.3 - d * 0.5):
                    plant(kit, kit.between(0.9, 1.5))
        elif one == "chair":
            with kit.at(at, y, 0.45, turn=-50 if at > x else 50):
                chair(kit, *[((1, 1, 1), "accent"), ((0.9, 0.88, 0.82), "own")][int(rng.integers(2))])
        elif one == "parasol":
            with kit.at(at, y, out - 0.25, tilt=7):
                shade(kit, *[((1, 1, 1), "accent"), ((0.4, 0.56, 0.55), "own"), ((0.9, 0.7, 0.4), "own")][
                    int(rng.integers(3))])
        elif one == "bicycle" and level > 1:
            with kit.at(x, y, 0.35, turn=4, tilt=-5):
                afloat.bicycle(kit, (1, 1, 1), "accent", basket=False)
        elif one == "cat":
            with kit.at(at, y + 0.96, out - 0.02, turn=90 if at > x else -90, scale=0.9):
                junk.cat(kit, [(0.3, 0.28, 0.27), (0.78, 0.56, 0.36)][int(rng.integers(2))])
        elif one == "screen":
            # Cloth tied to the railing against looks and wind.
            kit.use("canvas", (1, 1, 1), ["first", "second", "third"][int(rng.integers(3))])
            kit.box((x - wide / 2 + 0.06, y + 0.1, out - 0.07), (x + wide / 2 - 0.06, y + 0.92, out - 0.05), 0.0, 1)
        elif one == "crates":
            for j in range(2):
                kit.use("plain", [(0.72, 0.3, 0.26), (0.34, 0.5, 0.42)][j])
                kit.box((at - 0.22, y + j * 0.29, 0.2), (at + 0.22, y + j * 0.29 + 0.27, 0.52), 0.0, 0)
        elif one == "bird":
            # A house for birds on a pole.
            kit.use("timber", (0.66, 0.5, 0.36))
            kit.tube([(at, y, out - 0.2), (at, y + 1.5, out - 0.2)], 0.018, 4)
            kit.box((at - 0.13, y + 1.5, out - 0.32), (at + 0.13, y + 1.72, out - 0.08), 0.0, 1)
            kit.use("plain", (1, 1, 1), "accent")
            kit.prism([(at - 0.2, y + 1.7), (at + 0.2, y + 1.7), (at, y + 1.9)], out - 0.36, out - 0.04, 0.0)


def roof_garden(kit, half, y, deep, rng, near=True):
    """Tubs with small trees, a pergola, chairs and a parasol on a flat roof."""
    kit.use("deck", (0.86, 0.72, 0.56))
    kit.box((-half + 0.7, y, -deep * 0.5), (half * 0.35, y + 0.08, -0.7), 0.0, 0)
    y += 0.08
    x0, x1, z0, z1 = -half + 1.0, -half + 3.6, -deep * 0.46, -deep * 0.2
    kit.use("timber", (0.62, 0.48, 0.35))
    for x in (x0, x1):
        for z in (z0, z1):
            kit.box((x - 0.05, y, z - 0.05), (x + 0.05, y + 2.15, z + 0.05), 0.0, 1)
        kit.box((x - 0.04, y + 2.15, z0 - 0.3), (x + 0.04, y + 2.27, z1 + 0.3), 0.0, 2)
    for i in range(6):
        z = z0 + (z1 - z0) * i / 5
        kit.box((x0 - 0.3, y + 2.27, z - 0.03), (x1 + 0.3, y + 2.35, z + 0.03), 0.0, 0)
    for i in range(9):
        with kit.at(x0 + (x1 - x0) * float(rng.random()), y + 2.36, z0 + (z1 - z0) * float(rng.random())):
            homes.bush(kit, 0.45, None, 5 if near else 2)
    for x, z, size in ((half * 0.28, -0.95, 0.5), (half * 0.55, -1.0, 0.42), (-half * 0.25, -0.9, 0.36),
                       (half * 0.8, -1.2, 0.55)):
        kit.use("plaster", (0.74, 0.46, 0.33)).shade(0.15)
        with kit.at(x, y, z):
            kit.turned([(0.0, 0.0), (0.24, 0.0), (0.33, 0.5), (0.0, 0.48)], 8)
            with kit.at(0.0, 0.55 + size, 0.0):
                homes.bush(kit, size, None, 12 if near else 6)
    with kit.at(half * 0.02, y, -2.2):
        shade(kit, radius=1.25, high=2.3)
        for turn in (30, 160):
            a = math.radians(turn)
            with kit.at(math.sin(a) * 0.9, 0.0, math.cos(a) * 0.9, turn=turn + 180):
                chair(kit)
    # A bed for tomatoes, and a line with washing.
    kit.use("timber", (0.55, 0.42, 0.32))
    kit.box((half * 0.45, y - 0.08, -deep * 0.42), (half * 0.9, y + 0.35, -deep * 0.32), 0.0, 0)
    with kit.at(half * 0.67, y + 0.35, -deep * 0.37):
        homes.bush(kit, 0.45, (0.85, 0.3, 0.26), 14 if near else 7)

