# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints what years of use have left on the ground of the depot: R puddles,
G moss, B sand and dust, A stains (1 is clean), seen from above. Imported by
build.py."""
import numpy as np

import depot_plan as p
import noise as n

ACROSS = 2048

## Puddles: x, z, half their length and width.
PUDDLES = [(-2.0, -20.2, 2.3, 0.42), (11.5, -24.6, 1.5, 0.6), (-14.0, -25.0, 1.8, 0.55), (21.0, -20.3, 2.6, 0.4),
           (5.4, -28.9, 0.9, 0.7), (-27.5, -24.6, 1.6, 0.7), (-8.0, -16.1, 1.2, 0.3), (28.0, -24.2, 1.9, 0.5),
           (-26.6, -4.0, 1.1, 1.9), (24.0, 3.0, 0.45, 1.6), (-32.0, 2.0, 0.4, 2.2), (37.4, -8.0, 0.4, 2.4),
           (-9.0, 14.4, 2.0, 0.5), (12.0, 14.5, 1.7, 0.45), (-20.0, 20.0, 2.4, 0.4), (2.0, -14.5, 0.8, 0.3)]


def _near_path(x, z, path, reach):
    """How far every point is from a path, up to `reach` metres."""
    found = np.full(x.shape, reach)
    for (ax, az), (cx, cz) in zip(path, path[1:]):
        low_x, high_x = min(ax, cx) - reach, max(ax, cx) + reach
        low_z, high_z = min(az, cz) - reach, max(az, cz) + reach
        cols = np.flatnonzero((x[0] >= low_x) & (x[0] <= high_x))
        rows = np.flatnonzero((z[:, 0] >= low_z) & (z[:, 0] <= high_z))
        if not len(cols) or not len(rows):
            continue
        part = (slice(rows[0], rows[-1] + 1), slice(cols[0], cols[-1] + 1))
        px, pz = x[part] - ax, z[part] - az
        dx, dz = cx - ax, cz - az
        t = np.clip((px * dx + pz * dz) / (dx * dx + dz * dz), 0.0, 1.0)
        found[part] = np.minimum(found[part], np.hypot(px - t * dx, pz - t * dz))
    return found


def paint():
    x0, z0, width, depth = p.WEAR
    down = round(ACROSS * depth / width)
    metre = ACROSS / width
    z, x = np.mgrid[0:down, 0:ACROSS].astype(np.float64)
    x, z = (x + 0.5) / metre + x0, (z + 0.5) / metre + z0

    def field(seed, low, high=None, fall=0.9):
        return n.fractal(ACROSS, seed, low, high, fall)[:down]

    wide, middle, fine = field(811, 6, 60), field(812, 20, 200, 0.8), field(813, 80, None, 0.6)
    away = np.abs(x)
    cage = np.maximum(away - p.CAGE_X, np.abs(z) - p.CAGE_Z)
    lane, yard = z < p.PLATFORM[2], z < p.FAR_TRACK - 1.55
    track = np.full(x.shape, 9.0)
    for path in p.tracks():
        track = np.minimum(track, _near_path(x, z, path, 2.5))
    rail = np.abs(track - p.GAUGE)

    water = np.zeros_like(x)
    for px, pz, a, c in PUDDLES:
        d = np.hypot((x - px) / a, (z - pz) / c) + 0.2 * middle + 0.12 * wide + 0.05 * fine
        water = np.maximum(water, n.step(1.3, 0.55, d))
    water = np.maximum(water, 0.18 * n.step(1.0, 2.2, wide + 0.3 * middle))

    # Moss lives under the fence, at the foot of the walls, and between rails
    # where nothing runs any more.
    moss = 0.75 * n.step(0.8, 0.05, cage + 0.25 * middle)
    house = np.abs(z - p.FRONT)
    moss = np.maximum(moss, 0.6 * n.step(0.9, 0.05, house + 0.2 * middle))
    px0, px1, pz0, pz1 = p.PLATFORM
    edge = np.minimum(np.abs(z - pz0), np.abs(z - pz1))
    moss = np.maximum(moss, 0.5 * n.step(0.4, 0.05, edge + 0.1 * middle) * (x > px0) * (x < px1))
    rest = np.hypot(x - 33.0, (z - p.SIDING) * 3.0) < 14.0
    moss = np.maximum(moss, 0.55 * n.step(0.9, 0.3, track + 0.15 * middle) * rest)
    moss = moss * n.step(-0.9, 0.9, middle + 0.5 * wide)
    moss = np.maximum(moss, 0.42 * n.step(0.7, 2.3, 0.8 * wide + 0.6 * middle))

    # Sand from the cars lies along the rails; the lane is dusty.
    sand = 0.22 + 0.12 * wide + 0.1 * middle + 0.3 * n.step(1.2, 0.2, cage + 0.3 * middle)
    sand = np.maximum(sand, (0.52 + 0.1 * middle) * n.step(0.3, 0.03, rail + 0.04 * middle) * lane)
    table_x, table_z, radius = p.TABLE
    round_it = np.hypot(x - table_x, z - table_z)
    sand = np.maximum(sand, 0.5 * n.step(1.0, 0.1, np.abs(round_it - radius - 0.5) + 0.2 * middle))
    street = (away > p.EAST) & (away < p.EAST + p.STREET) & ~lane | (z > p.NEAR) & (z < p.NEAR + p.STREET)
    sand = np.where(street, 0.4 * sand, sand) * (1.0 - n.step(0.1, 0.5, water))

    # Between the rails is what drips from the cars; worst where they stand.
    dark = 0.26 * n.step(0.2, 2.0, 0.6 * wide + 0.7 * middle)
    between = n.step(0.75, 0.25, track + 0.08 * middle) * lane
    dark = np.maximum(dark, (0.3 + 0.1 * wide + 0.07 * middle) * between)
    for gx in p.gates():
        spot = np.hypot((x - gx) * 1.3, (z - p.FRONT - 1.0) * 0.5) + 0.25 * middle
        dark = np.maximum(dark, 0.38 * n.step(1.6, 0.2, spot) * (0.75 + 0.2 * middle))
    for sx, sz in ((-16.5, p.NEAR_TRACK), (-11.0, p.NEAR_TRACK), (14.0, p.FAR_TRACK), (19.5, p.FAR_TRACK), (2.9, -30.5),
                   (-36.1, -31.5), (33.0, p.SIDING), (35.0, -1.0), (35.0, 9.0)):
        spot = np.hypot((x - sx) * 0.6, z - sz) + 0.2 * middle + 0.1 * fine
        dark = np.maximum(dark, 0.4 * n.step(0.8, 0.1, spot))
    dark = np.where(yard, np.maximum(dark, 0.14 + 0.07 * wide), dark)
    return np.clip(np.stack([water, moss, sand, np.clip(1.0 - dark, 0.1, 1.0)], -1), 0.0, 1.0)
