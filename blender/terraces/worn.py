# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints what years of use have left on the streets: R puddles, G moss, B
sand and dust, A stains (1 is clean), seen from above. Imported by build.py."""
import numpy as np

import lanes as p
import noise as n

ACROSS = 2048

## Puddles: x, z, half their length and width.
PUDDLES = [(-17.0, -27.4, 2.4, 0.45), (3.4, -21.8, 2.0, 0.4), (19.0, -27.5, 2.6, 0.42), (-6.0, -14.6, 1.2, 0.4),
           (10.5, -15.0, 1.5, 0.45), (24.2, -4.0, 0.6, 1.5), (-24.2, 6.0, 0.6, 1.8), (-37.2, 3.0, 0.45, 2.4),
           (32.0, -7.0, 0.4, 2.2), (-9.0, 14.5, 2.0, 0.5), (12.0, 14.4, 1.7, 0.45), (0.4, -18.6, 1.0, 0.6),
           (-23.6, -35.4, 0.7, 0.5), (24.5, 22.4, 2.4, 0.8)]


def paint():
    x0, z0, width, depth = p.WEAR
    down = round(ACROSS * depth / width)
    metre = ACROSS / width
    z, x = np.mgrid[0:down, 0:ACROSS].astype(np.float64)
    x, z = (x + 0.5) / metre + x0, (z + 0.5) / metre + z0

    def field(seed, low, high=None, fall=0.9):
        return n.fractal(ACROSS, seed, low, high, fall)[:down]

    wide, middle, fine = field(701, 6, 60), field(702, 20, 200, 0.8), field(703, 80, None, 0.6)
    away = np.abs(x)
    cage = np.maximum(away - p.CAGE_X, np.abs(z) - p.CAGE_Z)

    grass = np.zeros_like(x, dtype=bool)
    for a, c, d, e in p.LAWNS:
        grass |= (away > a) & (away < c) & (z > d) & (z < e)
    grass |= (x > p.PLOT[0]) & (x < p.PLOT[1]) & (z < p.FAR_FRONT + p.GARDEN)
    green = n.blur(np.pad(grass.astype(float), ((0, ACROSS - down), (0, 0))), 1.5)[:down]

    water = np.zeros_like(x)
    for px, pz, a, b in PUDDLES:
        d = np.hypot((x - px) / a, (z - pz) / b) + 0.2 * middle + 0.12 * wide + 0.05 * fine
        water = np.maximum(water, n.step(1.3, 0.55, d))
    water = np.maximum(water, 0.2 * n.step(1.0, 2.2, wide + 0.3 * middle)) * (1.0 - green)

    # Moss lives under the fence, along the walls and at the foot of houses.
    moss = 0.75 * n.step(0.8, 0.05, cage + 0.25 * middle)
    for edge in (np.abs(z - p.FAR - p.WALL_IN), np.abs(z - p.NEAR + p.WALL_IN), np.abs(away - p.EAST + p.WALL_IN)):
        inside = (away < p.EAST) & (z > p.FAR) & (z < p.NEAR)
        moss = np.maximum(moss, 0.75 * n.step(0.7, 0.2, edge + 0.2 * middle) * inside)
    house = np.where(away < p.INNER, z - p.FAR_FRONT, 9.0)
    moss = np.maximum(moss, 0.6 * n.step(0.6, 0.05, np.abs(house) + 0.15 * middle))
    moss = moss * n.step(-0.9, 0.9, middle + 0.5 * wide)
    moss = np.maximum(moss, 0.42 * n.step(0.6, 2.2, 0.8 * wide + 0.6 * middle)) * (1.0 - green)

    # Dust on the slabs; the grass wears thin where people cut the corner.
    sand = 0.24 + 0.12 * wide + 0.1 * middle + 0.3 * n.step(1.2, 0.2, cage + 0.3 * middle)
    way = np.maximum(away - p.LAWNS[0][0], 0.0)
    there = n.step(1.1, 0.0, way + 0.25 * middle) * (np.abs(z) > p.CAGE_Z) * (z > p.FAR)
    sand = np.maximum(sand, 0.62 * there)
    bare = n.step(1.3, 2.3, 0.7 * wide + 0.8 * middle) * 0.62
    sand = np.where(grass, np.maximum(bare, np.where((sand > 0.56) & (z > p.FAR), sand, 0.0)), sand)
    x_mill, z_mill = p.MILL
    ring = n.step(1.0, 0.0, np.abs(np.hypot(x - x_mill, z - z_mill) - 5.6) + 0.2 * middle)
    sand = np.maximum(sand, 0.6 * ring * grass)
    # Rain washes the streets.
    street = (z < p.FAR) & (z > p.FAR - p.STREET) | (z > p.NEAR) & (z < p.NEAR + p.STREET)
    street |= (away > p.EAST) & (away < p.EAST + p.STREET) & (z > p.FAR)
    sand = np.where(street, 0.4 * sand, sand)
    sand = sand * (1.0 - n.step(0.1, 0.5, water))

    # Tracks of wheels, oil where cars are parked.
    dark = 0.24 * n.step(0.2, 2.0, 0.6 * wide + 0.7 * middle)
    for at, along in ((p.FAR - p.STREET / 2, z), (p.NEAR + p.STREET / 2, z), (p.EAST + p.STREET / 2, away)):
        for wheel in (-2.3, -0.8, 0.8, 2.3):
            track = np.abs(along - at - wheel) + 0.05 * middle
            dark = np.maximum(dark, 0.22 * n.step(0.3, 0.05, track))
    for px, pz in ((-21.0, -22.6), (-7.5, -22.6), (12.0, -22.6), (4.5, -26.8), (19.0, -26.8), (-14.0, -26.8)):
        spot = np.hypot(x - px, z - pz) + 0.2 * middle + 0.1 * fine
        dark = np.maximum(dark, 0.5 * n.step(0.6, 0.1, spot))
    dark = dark * (1.0 - 0.6 * green)
    return np.clip(np.stack([water, moss, sand, np.clip(1.0 - dark, 0.1, 1.0)], -1), 0.0, 1.0)
