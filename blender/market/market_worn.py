# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints what years of markets have left on the square: R puddles, G moss, B
sand and dust, A stains (1 is clean), seen from above. Imported by
build.py."""
import numpy as np

import market_plan as p
import noise as n

ACROSS = 2048

## Puddles: x, z, half their length and width.
PUDDLES = [(-13.1, -16.2, 1.5, 0.4), (3.6, -16.4, 1.8, 0.5), (14.6, -15.8, 1.1, 0.35), (-21.3, -21.6, 1.9, 0.5),
           (-4.5, -21.0, 1.2, 0.5), (18.2, -22.4, 1.8, 0.5), (25.5, -19.8, 1.0, 0.6), (-26.0, -33.5, 0.6, 2.0),
           (29.0, -34.5, 0.6, 2.2), (-28.5, 2.0, 0.7, 2.0), (28.3, 9.0, 0.7, 1.7), (-34.5, -19.0, 1.3, 0.8),
           (33.8, -14.0, 1.1, 1.4), (-10.0, 17.0, 2.0, 0.6), (13.0, 18.6, 1.7, 0.6)]


def paint():
    x0, z0, width, depth = p.WEAR
    down = round(ACROSS * depth / width)
    metre = ACROSS / width
    z, x = np.mgrid[0:down, 0:ACROSS].astype(np.float64)
    x, z = (x + 0.5) / metre + x0, (z + 0.5) / metre + z0

    def field(seed, low, high=None, fall=0.9):
        return n.fractal(ACROSS, seed, low, high, fall)[:down]

    wide, middle, fine = field(1201, 6, 60), field(1202, 20, 200, 0.8), field(1203, 80, None, 0.6)
    cage = np.maximum(np.abs(x) - p.CAGE_X, np.abs(z) - p.CAGE_Z)
    house = np.minimum(z - p.FAR_FRONT, p.SIDE_FRONT - np.abs(x))
    kerb = np.abs(z - p.FAR_FRONT - p.PAVEMENT)
    spring = np.hypot(x - p.FOUNTAIN[0], z - p.FOUNTAIN[1]) - p.FOUNTAIN_R

    water = np.zeros_like(x)
    for px, pz, a, b in PUDDLES:
        d = np.hypot((x - px) / a, (z - pz) / b) + 0.2 * middle + 0.12 * wide + 0.05 * fine
        water = np.maximum(water, n.step(1.3, 0.55, d))
    # What splashes over the rim of the fountain.
    water = np.maximum(water, 0.75 * n.step(0.7, 0.0, spring + 0.3 * middle + 0.15 * fine) * (spring > -0.4))
    water = np.maximum(water, 0.2 * n.step(1.0, 2.2, wide + 0.3 * middle))

    # Moss lives where nobody treads: along the cage, the walls and the kerb.
    moss = 0.6 * n.step(0.7, 0.05, cage + 0.25 * middle)
    moss = np.maximum(moss, 0.55 * n.step(0.5, 0.05, house + 0.15 * middle) * (house > 0))
    moss = np.maximum(moss, 0.5 * n.step(0.35, 0.05, kerb + 0.1 * middle))
    moss = np.maximum(moss, 0.5 * n.step(0.5, 0.0, np.abs(spring) + 0.2 * middle))
    lane = ((x > p.LANE_W[0]) & (x < p.LANE_W[1])) | ((x > p.LANE_E[0]) & (x < p.LANE_E[1]))
    moss = np.maximum(moss, 0.4 * lane * (z < p.FAR_FRONT))
    moss = moss * n.step(-0.9, 0.9, middle + 0.5 * wide)
    moss = np.maximum(moss, 0.3 * n.step(0.9, 2.4, 0.8 * wide + 0.6 * middle))

    sand = 0.24 + 0.1 * wide + 0.1 * middle + 0.18 * n.step(1.0, 0.2, cage + 0.3 * middle)
    dark = 0.2 * n.step(0.2, 2.0, 0.6 * wide + 0.7 * middle)
    # Under and before the stalls: straw, earth from the crates, spilt water.
    for sx, sz, turn, what, _ in (*p.STALLS, *p.STALLS_2, *p.STALLS_3):
        long, deep = (1.9, 1.5) if abs(turn) < 45 else (1.5, 1.9)
        d = np.hypot((x - sx) / long, (z - sz) / deep) + 0.3 * middle + 0.15 * wide
        near = n.step(1.35, 0.4, d)
        sand = np.maximum(sand, near * (0.5 if what in ("greens", "fruit", "baskets") else 0.36))
        dark = np.maximum(dark, near * (0.4 if what in ("fish", "greens") else 0.2))
        if what == "fish":
            water = np.maximum(water, 0.7 * n.step(1.3, 0.5, d + 0.3 * wide))
    sand = sand * (1.0 - n.step(0.1, 0.5, water))
    return np.clip(np.stack([water, moss, sand, np.clip(1.0 - dark, 0.1, 1.0)], -1), 0.0, 1.0)
