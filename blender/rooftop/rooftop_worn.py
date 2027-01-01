# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints what rain, wind and feet have left on the roof: R puddles, G moss, B
sand and dust, A stains (1 is clean), seen from above. Imported by
build.py."""
import numpy as np

import noise as n
import rooftop_plan as p
from rooftop_ground import walks

ACROSS = 2048

## Puddles, which no flat roof is without: x, z, half their length and width.
PUDDLES = [(-22.6, -18.0, 1.5, 0.7), (-6.6, -18.9, 1.3, 0.6), (6.2, -18.4, 1.5, 0.6), (11.4, -17.0, 1.2, 0.7),
           (23.6, -18.8, 1.1, 0.8),
           (-26.0, -12.6, 0.8, 1.1), (-29.0, -2.0, 0.6, 1.6), (26.2, 3.6, 0.8, 1.7), (28.6, -9.6, 0.7, 1.3),
           (-25.8, 8.6, 0.8, 1.3),
           (-15.0, 16.6, 2.2, 0.7), (3.6, 17.0, 1.9, 0.6), (19.0, 16.2, 2.3, 0.7)]


def paint():
    x0, z0, width, depth = p.WEAR
    down = round(ACROSS * depth / width)
    metre = ACROSS / width
    z, x = np.mgrid[0:down, 0:ACROSS].astype(np.float64)
    x, z = (x + 0.5) / metre + x0, (z + 0.5) / metre + z0

    def field(seed, low, high=None, fall=0.9):
        return n.fractal(ACROSS, seed, low, high, fall)[:down]

    wide, middle, fine = field(1301, 4, 40), field(1302, 14, 140, 0.8), field(1303, 60, None, 0.6)
    edge = np.minimum(np.minimum(p.ROOF_X - np.abs(x), z - p.ROOF_FAR), p.ROOF_NEAR - z) - p.THICK
    cage = np.maximum(np.abs(x) - p.CAGE_X, np.abs(z) - p.CAGE_Z)
    slabs = np.zeros(x.shape, dtype=bool)
    kerb = np.full(x.shape, 9.0)
    for a, c, e, f in walks():
        out = np.maximum(np.maximum(a - x, x - c), np.maximum(e - z, z - f))
        slabs |= out < 0.0
        kerb = np.minimum(kerb, np.abs(out))

    water = np.zeros_like(x)
    for px, pz, a, b in PUDDLES:
        d = np.hypot((x - px) / a, (z - pz) / b) + 0.24 * middle + 0.14 * wide + 0.05 * fine
        water = np.maximum(water, n.step(1.35, 0.55, d))
    water *= ~slabs
    water = np.maximum(water, 0.24 * n.step(0.9, 2.2, wide + 0.3 * middle))

    # Moss along the upstand, in the pebbles and beside the slabs.
    moss = 0.62 * n.step(1.0, 0.1, edge + 0.35 * middle)
    moss = np.maximum(moss, 0.55 * n.step(0.28, 0.02, kerb + 0.1 * middle) * ~slabs)
    moss = np.maximum(moss, 0.4 * n.step(0.35, 0.05, cage + 0.2 * middle))
    moss = moss * n.step(-0.9, 1.0, middle + 0.5 * wide)
    moss = np.maximum(moss, 0.34 * n.step(1.0, 2.4, 0.8 * wide + 0.6 * middle))

    # Dust that the wind lays down where a puddle dries: pale rims.
    rims = np.zeros_like(x)
    for px, pz, a, b in PUDDLES:
        d = np.hypot((x - px) / a, (z - pz) / b) + 0.24 * middle + 0.14 * wide
        rims = np.maximum(rims, np.exp(-((d - 1.35) / 0.22) ** 2))
    sand = 0.2 + 0.1 * wide + 0.1 * middle + 0.24 * rims * ~slabs
    dark = 0.16 * n.step(0.2, 2.0, 0.6 * wide + 0.7 * middle) + 0.12 * slabs * n.step(0.3, 1.8, middle)
    sand = sand * (1.0 - n.step(0.1, 0.5, water))
    return np.clip(np.stack([water, moss, sand, np.clip(1.0 - dark, 0.1, 1.0)], -1), 0.0, 1.0)
