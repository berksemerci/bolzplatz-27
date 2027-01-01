# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything in the park is, in the axes of the game: x along the
pitch, y up, z towards the camera, in metres. Imported by the other scripts;
the few numbers the game needs too are repeated in park_models.gd, and how
high the lawns are it finds in places.json."""
import math

import numpy as np

## Half size of the cage with its fence, and how far the gravel around it goes.
CAGE_X, CAGE_Z = 23.14, 13.14
RING_X, RING_Z = 26.3, 16.3
## The ground lies this much under the pitch, the water of the pond deeper.
GROUND, WATER = -0.03, -0.42
## The part of the ground that one chart of light covers: x0, x1, z0, z1.
LIT = (-47.0, 47.0, -64.0, 30.0)
## The part of the ground the map of its wear covers: x, z, width, depth.
WEAR = (-48.0, -66.0, 96.0, 96.0)
## The park ends at its railings: behind, at both ends, behind the camera.
FAR, END, NEAR = -72.0, 60.0, 44.0
## The fronts of the houses across the streets around it.
FAR_FRONT, END_FRONT, NEAR_FRONT = -85.0, 73.0, 57.0

## The bandstand and the round place it stands on.
BANDSTAND, PLAZA = (2.0, -38.9), 6.3
## The bridge over the arm of the pond: its middle, and half its span.
BRIDGE, SPAN = (-10.0, -36.4), 2.75
## The boat house: the middle of its front, which stands in the water.
BOATHOUSE = (13.8, -28.8)
LANDING = (17.2, -30.2, -24.6)
## The round garden with the sundial, and the radii of its beds and its path.
DIAL, ROUND = (-27.6, -25.6), (2.35, 2.55, 4.35, 4.6, 5.9)
ARCH = (-20.9, -18.6)
HUT = (-39.0, -30.6)
## The old trees with a bench around each.
OLD_TREES = ((28.4, -26.4), (-35.6, -19.4))
## The gate to the street.
GATE = (26.0, FAR)

## The bank of the pond, once around it.
POND = ((-16.9, -24.2), (-14.2, -20.5), (-8.0, -19.0), (0.0, -19.5), (7.0, -18.9), (13.6, -20.0), (17.9, -22.6),
        (19.2, -26.4), (17.6, -29.6), (13.6, -30.4), (9.6, -31.2), (6.2, -32.0), (1.8, -32.2), (-3.0, -32.2),
        (-6.2, -33.6), (-7.3, -36.4), (-6.3, -40.0), (-7.2, -44.0), (-10.6, -45.8), (-14.0, -43.6), (-14.2, -39.8),
        (-12.7, -36.4), (-13.6, -33.6), (-16.4, -30.8), (-17.9, -27.4))

## The paths: the points they lead through and how wide they are.
PATHS = (
    # Along the far bank, over the bridge and past the bandstand.
    (((-70.0, -30.0), (-48.0, -34.4), (-36.0, -35.6), (-24.0, -35.4), (-16.5, -36.5), (-10.0, -36.4), (-5.0, -36.8),
      (2.0, -37.2), (9.0, -38.2), (15.0, -38.4), (21.0, -35.6), (30.0, -33.4), (47.0, -33.0), (70.0, -36.0)), 2.3),
    # From the cage under the rose arch to the round garden and on.
    (((-19.9, -15.0), (-20.6, -17.6), (-21.6, -20.4), (-24.6, -23.2)), 1.9),
    (((-28.6, -29.6), (-28.4, -32.0), (-27.0, -35.4)), 1.9),
    (((-31.6, -27.0), (-36.0, -28.4), (-39.0, -29.0), (-41.6, -31.0), (-43.0, -34.2)), 1.7),
    # Past the boat house.
    (((20.8, -15.0), (21.4, -19.0), (22.6, -24.0), (22.0, -30.0), (21.0, -35.6)), 2.1),
    (((18.0, -31.6), (20.2, -31.2), (22.0, -30.0)), 1.5),
    # To the gate.
    (((23.0, -35.0), (24.8, -42.0), (23.6, -52.0), (25.4, -62.0), (26.0, -74.0)), 2.3),
    # Behind the bandstand, around the back of the pond.
    (((2.0, -42.0), (0.6, -48.0), (-6.0, -50.6), (-16.0, -50.0), (-22.0, -45.0), (-25.0, -35.6)), 1.9),
    # Out to both ends and behind the camera.
    (((25.0, 2.0), (34.0, 3.4), (47.0, 2.0), (70.0, 4.0)), 2.3),
    (((-25.0, -3.0), (-35.0, -4.6), (-47.0, -3.0), (-70.0, -5.0)), 2.3),
    (((-70.0, 25.0), (-47.0, 24.0), (-26.0, 23.4), (0.0, 24.2), (26.0, 23.2), (47.0, 24.4), (70.0, 25.0)), 2.3),
    (((0.0, 15.0), (0.0, 24.2)), 2.3))

## Flower beds on the lawns: middle, half their length and width, a turn in
## degrees, and what grows in them (see planting.py).
BEDS = ((-8.6, -17.55, 2.5, 0.52, 3, "border"), (8.4, -17.5, 2.5, 0.52, -3, "lavender"),
        (-15.2, -17.95, 1.9, 0.6, -12, "roses"), (14.6, -17.95, 1.9, 0.6, 12, "roses"),
        (-24.5, 19.4, 2.2, 0.6, 0, "border"), (24.5, 19.4, 2.2, 0.6, 0, "border"),
        (-9.0, 18.6, 2.4, 0.6, 0, "lavender"), (9.0, 18.6, 2.4, 0.6, 0, "tulips"),
        (30.5, -19.0, 2.2, 0.8, 18, "tulips"), (-31.0, -39.0, 2.6, 0.9, 8, "border"),
        (11.0, -42.4, 2.4, 0.8, -12, "border"))

## The swell of the lawns: x, z, how wide, how deep, how high.
SWELLS = ((-31.0, -45.0, 11.0, 7.0, 1.0), (14.0, -48.0, 9.0, 6.5, 0.9), (35.0, -42.0, 9.0, 7.0, 1.1),
          (-43.0, -22.0, 7.0, 7.0, 0.7), (40.0, -22.0, 8.0, 7.0, 0.8), (-12.0, -58.0, 14.0, 6.0, 0.9),
          (36.0, 14.0, 8.0, 7.0, 0.6), (-37.0, 13.0, 8.0, 7.0, 0.7), (-22.0, 33.0, 12.0, 6.0, 0.8),
          (18.0, 33.0, 12.0, 6.0, 0.7), (4.0, -60.0, 12.0, 6.0, 0.7))
## Where the ground stays level: x, z, from here it may rise, and is free to.
LEVEL = ((*BANDSTAND, 6.6, 10.0), (*DIAL, 6.2, 9.0), (*HUT, 4.0, 7.0), (*OLD_TREES[0], 2.2, 5.0),
         (*OLD_TREES[1], 2.2, 5.0), (13.8, -33.0, 5.0, 8.0), (-10.0, -36.4, 5.0, 8.0))


def spline(points, step=0.55, closed=False):
    """A smooth line through points of x and z, cut into even steps."""
    p = np.asarray(points, dtype=float)
    if closed:
        p = np.concatenate([p[-1:], p, p[:2]])
    else:
        p = np.concatenate([2 * p[:1] - p[1:2], p, 2 * p[-1:] - p[-2:-1]])
    fine = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        t = np.linspace(0.0, 1.0, 24, endpoint=False)[:, None]
        fine.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                           + (3 * b - a - 3 * c + d) * t ** 3))
    fine = np.concatenate([*fine, p[-2:-1]])
    along = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(fine, axis=0), axis=1))])
    count = max(2, round(along[-1] / step))
    at = np.linspace(0.0, along[-1], count + 1)
    out = np.stack([np.interp(at, along, fine[:, k]) for k in (0, 1)], -1)
    return out[:-1] if closed else out


def beside(line, out):
    """A line `out` metres to the right of another, as one walks along it."""
    way = np.gradient(line, axis=0)
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
    return line + np.stack([-way[:, 1], way[:, 0]], -1) * out


def circle(x, z, radius, step=0.45):
    count = max(12, round(2 * math.pi * radius / step))
    a = np.arange(count) / count * 2 * math.pi
    return np.stack([x + np.sin(a) * radius, z + np.cos(a) * radius], -1)


def oval(x, z, half, deep, turn, step=0.35):
    """The edge of a flower bed: long, with round ends."""
    count = max(16, round(2 * math.pi * math.sqrt((half ** 2 + deep ** 2) / 2) / step))
    a = np.arange(count) / count * 2 * math.pi
    px = np.sign(np.sin(a)) * np.abs(np.sin(a)) ** 0.75 * half
    pz = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** 0.75 * deep
    s, c = math.sin(math.radians(turn)), math.cos(math.radians(turn))
    return np.stack([x + px * c + pz * s, z - px * s + pz * c], -1)


BANK = spline(POND, 0.5, closed=True)
LINES = [(spline(points), wide) for points, wide in PATHS]


def inside(outline, x, z):
    """True for every point that lies within a closed outline."""
    x, z = np.asarray(x, dtype=float), np.asarray(z, dtype=float)
    found = np.zeros(x.shape, dtype=bool)
    a, b = outline, np.roll(outline, -1, 0)
    for (ax, az), (bx, bz) in zip(a, b):
        if az == bz:
            continue
        found ^= ((az > z) != (bz > z)) & (x < (bx - ax) * (z - az) / (bz - az) + ax)
    return found


def away(line, x, z, closed=False):
    """How far points are from a line."""
    x, z = np.asarray(x, dtype=float), np.asarray(z, dtype=float)
    a = line if closed else line[:-1]
    b = np.roll(line, -1, 0) if closed else line[1:]
    least = np.full(x.shape, 1e9)
    for (ax, az), (bx, bz) in zip(a, b):
        dx, dz = bx - ax, bz - az
        t = np.clip(((x - ax) * dx + (z - az) * dz) / max(dx * dx + dz * dz, 1e-9), 0.0, 1.0)
        least = np.minimum(least, np.hypot(x - ax - t * dx, z - az - t * dz))
    return least


def _step(low, high, x):
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def height(x, z):
    """How high the ground is: it swells a little away from the cage, the
    pond and whatever is built."""
    x, z = np.asarray(x, dtype=float), np.asarray(z, dtype=float)
    swell = np.zeros(x.shape)
    for sx, sz, wide, deep, high in SWELLS:
        swell += high * np.exp(-((x - sx) / wide) ** 2 - ((z - sz) / deep) ** 2)
    ring = np.maximum(np.abs(x) - RING_X, np.abs(z) - RING_Z)
    free = _step(0.5, 7.0, ring) * _step(1.0, 7.0, away(BANK, x, z, True)) * (1.0 - inside(BANK, x, z))
    for lx, lz, near, far in LEVEL:
        free = free * _step(near, far, np.hypot(x - lx, z - lz))
    # The camera looks over the near side: it stays low.
    free = free * np.where((z > 0) & (np.abs(x) < RING_X), 0.5, 1.0)
    return GROUND + swell * free


def high(x, z):
    """The same for one point, as a number."""
    return float(height(np.array([x]), np.array([z]))[0])


def on_path(x, z, more=0.0):
    """True where there is gravel: the ring, the paths, the round places."""
    x, z = np.asarray(x, dtype=float), np.asarray(z, dtype=float)
    dx, dz = np.abs(x) - (RING_X - 2.6), np.abs(z) - (RING_Z - 2.6)
    found = np.where((dx > 0) & (dz > 0), np.hypot(np.maximum(dx, 0), np.maximum(dz, 0)) - 2.6,
                     np.maximum(dx, dz) - 2.6) < more
    for line, wide in LINES:
        found |= away(line, x, z) < wide / 2 + more
    found |= np.hypot(x - BANDSTAND[0], z - BANDSTAND[1]) < PLAZA + more
    far = np.hypot(x - DIAL[0], z - DIAL[1])
    return found & ~(far < ROUND[4]) | (far > ROUND[1] - more) & (far < ROUND[2] + more) | _ways_in(x, z, more)


def _ways_in(x, z, more):
    """The ways through the outer beds of the round garden."""
    dx, dz = x - DIAL[0], z - DIAL[1]
    far = np.hypot(dx, dz)
    found = np.zeros(np.shape(x), dtype=bool)
    for turn in WAYS_IN:
        a = math.radians(turn)
        along = dx * math.sin(a) + dz * math.cos(a)
        across = np.abs(dx * math.cos(a) - dz * math.sin(a))
        found |= (along > 0) & (across < 0.95 + more) & (far > ROUND[1]) & (far < ROUND[4] + 0.6)
    return found


## Where they are, in degrees from the camera's side.
WAYS_IN = (52.0, -166.0, -110.0)
## The part of the water the map of its shores covers: x, z, width, depth.
BASIN = (-20.0, -47.5, 40.0, 30.0)
