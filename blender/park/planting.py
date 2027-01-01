# SPDX-License-Identifier: GPL-2.0-or-later
"""Plants for beds and borders, leaf by leaf. Those that stand in many copies
are drawn like tufts of grass (tufts.gdshader): they take the light of the
ground they grow on, so their paint holds what shade there is between their
leaves. Imported by the scripts of the park and of the allotments.

Every plant stands on the origin. `kit` only gets the material "plain" here.
"""
import math

import numpy as np

import textures

TURN = 2.399963
GREEN = (0.4, 0.54, 0.25)
DARK = (0.2, 0.3, 0.14)
GREY = (0.52, 0.6, 0.47)
## Flowers as they stand together in the beds of an old park.
WHITE, CREAM, ROSE, RED = (0.96, 0.95, 0.9), (0.96, 0.87, 0.62), (0.93, 0.6, 0.66), (0.8, 0.25, 0.25)
YELLOW, APRICOT, LILAC, VIOLET = (0.96, 0.78, 0.3), (0.95, 0.66, 0.44), (0.7, 0.58, 0.82), (0.47, 0.38, 0.68)


def tint(kit, tone, spread=0.0):
    """The next faces in this colour, a little lighter or darker by chance."""
    k = 1.0 + (kit.rng.uniform(-spread, spread) if spread else 0.0)
    kit.paint = tuple(textures.c(*(min(t * k, 1.0) for t in tone)))


def start(kit):
    kit.density = 0.0
    kit.use("plain")


def leaf(kit, foot, way, long, wide, rise=0.9, droop=0.5, low=DARK, top=GREEN, twice=False):
    """A leaf folded along its rib: it starts at `foot`, rises and bends over
    towards `way`. `twice`: seen from below too, for materials that are not."""
    foot = np.asarray(foot, dtype=float)
    out = np.array((math.sin(way), 0.0, math.cos(way)))
    side = np.array((out[2], 0.0, -out[0])) * wide * 0.5
    flat = math.sqrt(max(0.0, 1.0 - min(rise, 0.999) ** 2))
    belly = foot + out * long * 0.5 * flat + np.array((0.0, long * 0.5 * rise, 0.0))
    tip = belly + out * long * 0.5 * (flat * 0.6 + 0.4) + np.array((0.0, long * 0.5 * (rise - droop), 0.0))
    fold = np.array((0.0, wide * 0.18, 0.0))
    p = [foot, belly + side + fold, belly, belly - side + fold, tip]
    tint(kit, low)
    under = [[0, 2, 1], [0, 3, 2]]
    over = [[1, 2, 4], [2, 3, 4]]
    kit.add(p, under, [(0, 0)] * 6)
    tint(kit, top)
    kit.add(p, over, [(0, 0)] * 6)
    if twice:
        kit.add(p, [f[::-1] for f in under + over], [(0, 0)] * 12)


def stem(kit, foot, top, thick=0.008, tone=(0.42, 0.54, 0.28)):
    """A stalk: one thin triangle turned towards the camera's side."""
    foot, top = np.asarray(foot, dtype=float), np.asarray(top, dtype=float)
    tint(kit, tone)
    kit.add([foot - (thick, 0, 0), foot + (thick, 0, 0), top], [[0, 1, 2]], [(0, 0)] * 3)


def cup(kit, at, r, high, tone, sides=5, open_=0.9, dark=0.72):
    """A flower like a cup: darker where its petals meet."""
    a = np.arange(sides) / sides * 2 * math.pi + kit.rng.uniform(0, 6)
    ring = lambda radius, y: np.stack([at[0] + np.sin(a) * radius, np.full(sides, at[1] + y),
                                       at[2] + np.cos(a) * radius], -1)
    low, rim = ring(r, high * 0.42), ring(r * open_, high)
    p = [np.asarray(at, dtype=float), *low, *rim]
    tint(kit, tuple(t * dark for t in tone), 0.05)
    kit.add(p, [[0, 1 + k, 1 + (k + 1) % sides] for k in range(sides)], [(0, 0)] * 3 * sides)
    tint(kit, tone, 0.07)
    kit.add(p, [[1 + k, 1 + (k + 1) % sides, 1 + sides + (k + 1) % sides, 1 + sides + k] for k in range(sides)],
            [(0, 0)] * 4 * sides)


def disc(kit, at, r, tone, heart=(0.93, 0.74, 0.2), sides=7, tilt=0.35):
    """A flat flower with an eye, turned a little to the light."""
    a = np.arange(sides) / sides * 2 * math.pi + kit.rng.uniform(0, 6)
    lean = kit.rng.uniform(-tilt, tilt, 2) + (0.0, tilt * 0.8)
    at = np.asarray(at, dtype=float)
    for radius, up, colour in ((r, 0.0, tone), (r * 0.34, r * 0.16, heart)):
        x, z = np.sin(a) * radius, np.cos(a) * radius
        ring = np.stack([at[0] + x, at[1] + up - x * lean[0] - z * lean[1], at[2] + z], -1)
        tint(kit, colour, 0.06)
        kit.add(ring, [list(range(sides))], [(0, 0)] * sides)


def spike(kit, foot, high, r, tone, share=0.5, lean=0.0, way=0.0, sides=3):
    """A flower spike on a stalk, as lavender and salvia have."""
    foot = np.asarray(foot, dtype=float)
    out = np.array((math.sin(way), 0.0, math.cos(way))) * lean * high
    top = foot + out + (0.0, high, 0.0)
    base = foot + out * (1 - share) + (0.0, high * (1 - share), 0.0)
    stem(kit, foot, base + (0.0, 0.02, 0.0), 0.005, (0.46, 0.55, 0.38))
    a = np.arange(sides) / sides * 2 * math.pi + kit.rng.uniform(0, 6)
    belly = base * 0.62 + top * 0.38
    ring = np.stack([belly[0] + np.sin(a) * r, np.full(sides, belly[1]), belly[2] + np.cos(a) * r], -1)
    p = [base, *ring, top]
    tint(kit, tuple(t * 0.8 for t in tone), 0.1)
    kit.add(p, [[0, 1 + k, 1 + (k + 1) % sides] for k in range(sides)], [(0, 0)] * 3 * sides)
    tint(kit, tone, 0.1)
    kit.add(p, [[1 + k, sides + 1, 1 + (k + 1) % sides][::-1] for k in range(sides)], [(0, 0)] * 3 * sides)


def rose(kit, at, r, tone):
    """A full bloom: an open cup with a bud inside."""
    cup(kit, at, r, r * 0.8, tone, 6, 1.12, 0.78)
    at = np.asarray(at, dtype=float) + (0.0, r * 0.35, 0.0)
    cup(kit, at, r * 0.62, r * 0.66, tuple(min(t * 1.06, 1.0) for t in tone), 5, 0.55, 0.7)


def bloom(kit, at, way, r, tone):
    """A full flower that looks along `way`: a dark rim, a pale heart."""
    way = np.asarray(way, dtype=float)
    way = way / max(np.linalg.norm(way), 1e-9)
    side = np.cross(way, (0.0, 1.0, 0.0) if abs(way[1]) < 0.9 else (1.0, 0.0, 0.0))
    side /= np.linalg.norm(side)
    up = np.cross(side, way)
    a = np.arange(6) / 6 * 2 * math.pi + kit.rng.uniform(0, 6)
    ring = lambda radius, out: np.asarray(at) + way * out + np.outer(np.cos(a), side * radius) + np.outer(np.sin(a),
                                                                                                          up * radius)
    points = [*ring(r, 0.0), *ring(r * 0.55, r * 0.42)]
    tint(kit, tuple(t * 0.8 for t in tone), 0.06)
    kit.add(points, [[k, k + 6, (k + 1) % 6 + 6, (k + 1) % 6] for k in range(6)], [(0, 0)] * 24)
    tint(kit, tuple(min(t * 1.08, 1.0) for t in tone), 0.06)
    kit.add(points, [[11, 10, 9, 8, 7, 6]], [(0, 0)] * 6)


def tuft(kit, at, r, tone=(0.3, 0.4, 0.2)):
    """A lump of leaves that fills what stands behind the single ones."""
    tint(kit, tone, 0.16)
    with kit.at(*at, turn=kit.between(0, 90), tilt=kit.between(-35, 35)):
        kit.turned([(0.0, -r), (r, -r * 0.1), (r * 0.6, r * 0.6), (0.0, r * 0.8)], 6)


# --- beds of a park -----------------------------------------------------------------------

def _spots(kit, count, wide, deep):
    """Places over a patch, none too close to another."""
    out = []
    for _ in range(count):
        best = max((kit.rng.uniform((-wide / 2, -deep / 2), (wide / 2, deep / 2)) for _ in range(7)),
                   key=lambda q: min((float(np.hypot(*(q - o))) for o in out), default=1.0))
        out.append(best)
    return out


def tulips(kit, wide=0.95, deep=0.62, count=20):
    start(kit)
    for i, (x, z) in enumerate(_spots(kit, count, wide, deep)):
        high = kit.between(0.3, 0.42)
        way = kit.between(0, 6.28)
        for k in range(1 + i % 2):
            leaf(kit, (x, -0.01, z), way + k * 2.6, kit.between(0.2, 0.28), 0.055, 0.88, 0.5, (0.27, 0.38, 0.23),
                 (0.47, 0.6, 0.38))
        top = (x + kit.between(-0.02, 0.02), high, z + kit.between(-0.02, 0.02))
        stem(kit, (x, 0.0, z), (top[0], high + 0.02, top[2]), 0.009)
        tone = (ROSE, WHITE, RED, CREAM)[int((x / wide + 0.5) * 2.0 + (z > 0) * 1.3 + kit.between(0, 0.7)) % 4]
        cup(kit, top, 0.036, 0.085, tone)


def roses(kit, high=0.62, wide=0.34, leaves=74, blooms=13, tones=(ROSE, WHITE, ROSE, RED)):
    """A rose bush as gardeners keep them."""
    start(kit)
    for i in range(leaves):
        a, up = i * TURN, 1.0 - 1.25 * (i + 0.5) / leaves
        r = wide * math.sqrt(max(0.1, 1.0 - up * up)) * kit.between(0.55, 1.0)
        y = high * (0.48 + 0.42 * up) + kit.between(-0.04, 0.04)
        light = 0.72 + 0.3 * (y / high)
        leaf(kit, (math.sin(a) * r * 0.75, y - 0.03, math.cos(a) * r * 0.75), a + kit.between(-0.7, 0.7),
             kit.between(0.1, 0.16), 0.085, kit.between(0.2, 0.7), 0.6, tuple(t * light for t in (0.2, 0.28, 0.15)),
             tuple(t * light for t in (0.37, 0.48, 0.24)))
    for k in range(3):
        stem(kit, (0.02 * k - 0.02, -0.02, 0.0), (0.12 * math.sin(k * 2.1), high * 0.5, 0.12 * math.cos(k * 2.1)),
             0.012,
             (0.33, 0.27, 0.2))
    for i in range(blooms):
        a, up = i * TURN + 0.9, 0.95 - 0.95 * (i + 0.5) / blooms
        r = wide * math.sqrt(max(0.05, 1.0 - up * up)) * 1.02
        rose(kit, (math.sin(a) * r, high * (0.5 + 0.46 * up), math.cos(a) * r), kit.between(0.045, 0.06),
             tones[i % len(tones)])


def lavender(kit, r=0.3, high=0.5, spikes=32):
    start(kit)
    for i in range(26):
        a = i * TURN
        leaf(kit, (math.sin(a) * r * 0.25, 0.0, math.cos(a) * r * 0.25), a, kit.between(0.2, 0.3), 0.03,
             kit.between(0.6, 0.9), 0.35, (0.3, 0.37, 0.28), (0.55, 0.62, 0.5))
    for i in range(spikes):
        a, out = i * TURN, math.sqrt((i + 0.5) / spikes)
        spike(kit, (math.sin(a) * r * 0.4 * out, 0.08, math.cos(a) * r * 0.4 * out),
              high * kit.between(0.72, 1.0) - 0.08,
              0.021, LILAC if i % 3 else VIOLET, 0.42, 0.52 * out, a)


def border(kit, wide=1.1, deep=0.8):
    """What grows in a border: broad leaves in front, daisies, spikes behind."""
    start(kit)
    for x, z, size in ((-wide * 0.3, deep * 0.24, 1.0), (wide * 0.27, deep * 0.3, 0.85)):
        for i in range(13):
            a = i * TURN
            t = i / 13
            leaf(kit, (x + math.sin(a) * 0.03, 0.02 + 0.06 * t, z + math.cos(a) * 0.03), a,
                 0.27 * size * (1.0 - 0.3 * t), 0.14 * size, 0.45 + 0.4 * t, 0.75, (0.24, 0.35, 0.22),
                 (0.5, 0.64, 0.4) if i % 2 else (0.44, 0.58, 0.36))
    for i, (x, z) in enumerate(_spots(kit, 15, wide * 0.8, deep * 0.45)):
        high = kit.between(0.34, 0.5)
        stem(kit, (x, 0.0, z - 0.02), (x, high, z), 0.008)
        leaf(kit, (x, high * 0.2, z), i * TURN, 0.24, 0.07, 0.6, 0.6)
        leaf(kit, (x, high * 0.45, z), i * TURN + 2.0, 0.18, 0.06, 0.5, 0.7)
        disc(kit, (x, high, z), kit.between(0.045, 0.06), WHITE if i % 3 else ROSE)
    for i, (x, z) in enumerate(_spots(kit, 15, wide * 0.9, deep * 0.3)):
        z -= deep * 0.3
        leaf(kit, (x, 0.0, z), i * TURN, 0.34, 0.08, 0.8, 0.5)
        leaf(kit, (x, 0.04, z), i * TURN + 2.4, 0.28, 0.07, 0.6, 0.6)
        spike(kit, (x, 0.05, z), kit.between(0.5, 0.72), 0.03, VIOLET if i % 4 else ROSE, 0.5, 0.06, i * TURN)


BED_KINDS = {"Tulips": tulips, "Roses": roses, "Lavender": lavender, "Border": border}


# --- what is clipped, and baked where it stands -----------------------------------------------

def clipped(kit, chance=0.0):
    """Box that has been cut: a kit of walls has the grass whose short strokes
    look like its small leaves."""
    kit.use("lawn", (0.66, 0.78, 0.56), size=0.55).shade(chance)


def box_hedge(kit, line, high=0.34, deep=0.3, closed=False, foot=None):
    """A clipped edge of box along a line of x and z. `foot` gives the height
    of the ground at a point."""
    line = np.asarray(line, dtype=float)
    way = np.roll(line, -1, 0) - np.roll(line, 1, 0) if closed else np.gradient(line, axis=0)
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
    side = np.stack([-way[:, 1], way[:, 0]], -1)
    low = np.array([foot(*q) if foot else 0.0 for q in line])
    clipped(kit, 0.06)
    profile = [(0.5, -0.04), (0.54, 0.4), (0.5, 0.86), (0.3, 1.0), (-0.3, 1.0), (-0.5, 0.86), (-0.54, 0.4),
               (-0.5, -0.04)]
    rows = []
    for out, y in profile:
        wob = kit.rng.uniform(-0.016, 0.016, (len(line), 2))
        rows.append([(q[0] + d[0] * (out * deep + e[0]), h + y * high + e[1] * (y > 0.1),
                      q[1] + d[1] * (out * deep + e[0]))
                     for q, d, h, e in zip(line, side, low, wob)])
    kit.surface(rows, closed_u=closed)
    if not closed:
        for i, turned in ((0, False), (-1, True)):
            ring = [row[i] for row in rows]
            kit.add(ring[::-1] if turned else ring, [list(range(len(ring)))], [(p[2] + p[0], p[1]) for p in ring])


def topiary(kit, kind="ball", size=0.45):
    """Box cut into a ball, a cone or a ball on a stem."""
    kit.density = 0.0
    clipped(kit, 0.08)
    if kind == "cone":
        rows = [(size * 0.8, 0.02), (size * 0.86, 0.12), (size * 0.62, size * 1.1), (size * 0.33, size * 2.1),
                (0.06, size * 2.85), (0.0, size * 2.92)]
    else:
        base = 0.0 if kind == "ball" else 0.75
        rows = [(size * math.cos(a), base + size * 0.92 + size * math.sin(a)) for a in np.linspace(-1.15, 1.5, 9)]
        if base:
            kit.use("ballast", (0.5, 0.38, 0.28))
            kit.tube([(0, 0, 0), (0, base + 0.2, 0)], 0.03, 5)
            clipped(kit, 0.08)
    sides = 12
    skin = []
    for r, y in rows:
        skin.append([(math.sin(a) * r * (1 + kit.between(-0.05, 0.05)), y + kit.between(-0.015, 0.015),
                      math.cos(a) * r * (1 + kit.between(-0.05,
                                                         0.05))) for a in np.arange(sides) / sides * 2 * math.pi])
    kit.surface(skin, closed_u=True)


def climbing(kit, path, tones, dense=26, wide=0.2, size=0.14, blooms=0.35):
    """What climbs along `path`, points of x, y and z: a woody stem, lumps of
    leaves, single ones on all sides and flowers that look out of them."""
    path = np.asarray(path, dtype=float)
    kit.density = 0.0
    kit.use("bark", (0.7, 0.6, 0.5))
    kit.tube(path, np.linspace(0.03, 0.012, len(path)), 5, caps=False)
    kit.use("plain")
    for a, c in zip(path, path[1:]):
        long = np.linalg.norm(c - a)
        for i in range(max(1, round(long * dense * 0.3))):
            tuft(kit, a + (c - a) * kit.between(0, 1) + kit.rng.normal(0.0, wide * 0.24, 3),
                 wide * kit.between(0.3, 0.46),
                 (0.22, 0.31, 0.15))
        for i in range(max(2, round(long * dense * 1.35))):
            way = kit.rng.normal(size=3)
            way[1] = abs(way[1]) * 0.6
            way /= np.linalg.norm(way)
            at = a + (c - a) * kit.between(0, 1) + way * wide * kit.between(0.3, 0.85)
            k = kit.between(0.75, 1.15)
            if kit.rng.random() < blooms:
                bloom(kit, at + way * 0.05, way, kit.between(0.05, 0.075), tones[int(kit.rng.integers(len(tones)))])
            else:
                leaf(kit, at, math.atan2(way[0], way[2]), kit.between(0.8, 1.3) * size, size * 0.72,
                     kit.between(-0.2, 0.6),
                     0.6, tuple(t * k for t in (0.24, 0.34, 0.17)), tuple(t * k for t in (0.4, 0.52, 0.25)))
