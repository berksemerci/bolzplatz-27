# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints what years of use have left on the banks: R puddles, G moss, B sand
and dust, A stains (1 is clean), seen from above. Imported by build.py."""
import numpy as np

import noise as n
import spots as p

ACROSS = 2048

## Puddles: x, z, half their length and width.
PUDDLES = [(-20.0, -19.2, 1.7, 0.5), (4.8, -19.6, 1.3, 0.45), (16.0, -19.0, 2.0, 0.55), (-6.0, -14.4, 1.2, 0.4),
           (10.5, -14.2, 1.5, 0.45), (-14.0, -34.6, 1.8, 0.6), (12.6, -34.2, 1.6, 0.5), (24.0, -35.8, 1.9, 0.6),
           (-27.5, -36.0, 1.6, 0.6), (24.2, -4.0, 0.6, 1.5), (-24.3, 6.0, 0.6, 1.8), (-34.5, 4.0, 1.4, 2.2),
           (35.0, -6.0, 1.2, 2.4), (-9.0, 16.4, 2.0, 0.6), (12.0, 15.6, 1.7, 0.5)]


def paint():
    x0, z0, width, depth = p.WEAR
    down = round(ACROSS * depth / width)
    metre = ACROSS / width
    z, x = np.mgrid[0:down, 0:ACROSS].astype(np.float64)
    x, z = (x + 0.5) / metre + x0, (z + 0.5) / metre + z0

    def field(seed, low, high=None, fall=0.9):
        return n.fractal(ACROSS, seed, low, high, fall)[:down]

    wide, middle, fine = field(601, 6, 60), field(602, 20, 200, 0.8), field(603, 80, None, 0.6)
    cage = np.maximum(np.abs(x) - p.CAGE_X, np.abs(z) - p.CAGE_Z)
    near_bank, far_bank = z - p.EDGE, p.FAR_EDGE - z
    house = z - p.FAR_FRONT

    grass = (z > p.VERGE[0]) & (z < p.VERGE[1]) & (np.abs(x) < p.ISLAND)
    for a, c in p.WAYS:
        grass &= ~((x > a) & (x < c))
    grass |= (np.abs(x) > p.LAWN_X[0]) & (np.abs(x) < p.LAWN_X[1]) & (z > p.LAWN_Z[0]) & (z < p.LAWN_Z[1])
    green = n.blur(np.pad(grass.astype(float), ((0, ACROSS - down), (0, 0))), 1.5)[:down]

    water = np.zeros_like(x)
    for px, pz, a, b in PUDDLES:
        d = np.hypot((x - px) / a, (z - pz) / b) + 0.2 * middle + 0.12 * wide + 0.05 * fine
        water = np.maximum(water, n.step(1.3, 0.55, d))
    water = np.maximum(water, 0.22 * n.step(1.0, 2.2, wide + 0.3 * middle)) * (1.0 - green)

    # Moss lives along the water, under the fence and at the foot of houses.
    moss = 0.75 * n.step(1.2, 0.5, near_bank + 0.3 * middle) * (near_bank > 0)
    moss = np.maximum(moss, 0.7 * n.step(1.2, 0.5, far_bank + 0.3 * middle) * (far_bank > 0))
    moss = np.maximum(moss, 0.75 * n.step(0.8, 0.05, cage + 0.25 * middle))
    moss = np.maximum(moss, 0.6 * n.step(0.5, 0.05, house + 0.15 * middle) * (house > 0))
    moss = moss * n.step(-0.9, 0.9, middle + 0.5 * wide)
    moss = np.maximum(moss, 0.5 * n.step(0.5, 2.2, 0.8 * wide + 0.6 * middle)) * (1.0 - green)

    # Sand from the path is carried over the slabs; the grass wears thin where
    # people cut the corner.
    sand = 0.3 + 0.12 * wide + 0.1 * middle + 0.3 * n.step(1.2, 0.2, cage + 0.3 * middle)
    for a, c in p.WAYS:
        d = np.maximum(np.maximum(a - x, x - c), 0.0)
        there = n.step(1.1, 0.0, d + 0.25 * middle) * (z > p.VERGE[0]) * (z < p.VERGE[1])
        sand = np.maximum(sand, 0.75 * there)
    bare = n.step(1.2, 2.2, 0.7 * wide + 0.8 * middle) * 0.7
    sand = np.where(grass, np.maximum(bare, np.where(sand > 0.7, sand, 0.0)), sand)
    sand = sand * (1.0 - n.step(0.1, 0.5, water))

    dark = 0.26 * n.step(0.2, 2.0, 0.6 * wide + 0.7 * middle)
    for s in (-1, 1):
        for wheel in (-2.6, -1.1, 1.1, 2.6):
            track = np.abs(x - s * sum(p.STREET) / 2 - wheel) + 0.05 * middle
            dark = np.maximum(dark, 0.22 * n.step(0.3, 0.05, track))
    dark = dark * (1.0 - 0.6 * green)
    return np.clip(np.stack([water, moss, sand, np.clip(1.0 - dark, 0.1, 1.0)], -1), 0.0, 1.0)
