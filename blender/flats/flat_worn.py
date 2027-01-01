# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints what years of use have left on the streets: R puddles, G moss, B
sand and dust, A stains (1 is clean), seen from above. Imported by build.py."""
import numpy as np

import flat_plan as p
import noise as n

ACROSS = 2048

## Puddles: x, z, half their length and width.
PUDDLES = [(-16.0, p.FAR - 0.5, 2.3, 0.4), (4.4, p.FAR - 0.45, 1.9, 0.34), (19.5, p.CURB + 0.5, 2.6, 0.4),
           (-8.5, p.CURB + 0.45, 2.0, 0.34), (-6.5, -14.7, 1.3, 0.36), (9.5, -14.9, 1.5, 0.4), (-37.0, 3.0, 0.4, 2.4),
           (32.2, -7.0, 0.4, 2.2), (-9.0, 14.5, 2.0, 0.45), (12.0, 14.3, 1.7, 0.4), (16.6, -20.0, 1.1, 0.4),
           (-19.5, -40.5, 1.1, 0.6), (-26.0, -43.0, 0.9, 1.2), (24.5, 22.4, 2.4, 0.8), (21.0, -30.6, 0.9, 0.35),
           (-3.0, -30.9, 1.0, 0.3)]


def paint():
    x0, z0, width, depth = p.WEAR
    down = round(ACROSS * depth / width)
    metre = ACROSS / width
    z, x = np.mgrid[0:down, 0:ACROSS].astype(np.float64)
    x, z = (x + 0.5) / metre + x0, (z + 0.5) / metre + z0

    def field(seed, low, high=None, fall=0.9):
        return n.fractal(ACROSS, seed, low, high, fall)[:down]

    wide, middle, fine = field(801, 6, 60), field(802, 20, 200, 0.8), field(803, 80, None, 0.6)
    away = np.abs(x)
    cage = np.maximum(away - p.CAGE_X, np.abs(z) - p.CAGE_Z)
    far, near = p.STRIP
    ex0, ex1, ez0, ez1 = p.END_LAWN
    nx0, nx1, nz0, nz1 = p.NEAR_LAWN
    grass = (away > ex0) & (away < ex1) & (z > ez0) & (z < ez1)
    grass |= (away > nx0) & (away < nx1) & (z > nz0) & (z < nz1)
    for a, c in (*p.LAWNS, p.CORNER):
        grass |= (x > a) & (x < c) & (z > far) & (z < near)
    grass |= (x > p.SQUARE[1]) & (x < p.EAST) & (z < p.FAR_FRONT - p.DEEP - 0.4) & (z > p.YARD_BACK)
    green = n.blur(np.pad(grass.astype(float), ((0, ACROSS - down), (0, 0))), 1.5)[:down]

    water = np.zeros_like(x)
    for px, pz, a, b in PUDDLES:
        d = np.hypot((x - px) / a, (z - pz) / b) + 0.2 * middle + 0.12 * wide + 0.05 * fine
        water = np.maximum(water, n.step(1.3, 0.55, d))
    water = np.maximum(water, 0.18 * n.step(1.0, 2.2, wide + 0.3 * middle)) * (1.0 - green)

    # Moss lives under the fence, at the foot of houses and round the fountain.
    moss = 0.7 * n.step(0.8, 0.05, cage + 0.25 * middle)
    house = np.where((x > p.SQUARE[1]) & (x < p.INNER), np.abs(z - p.FAR_FRONT), 9.0)
    house = np.minimum(house, np.where(z > p.FAR, np.abs(away - p.SIDE_FRONT), 9.0))
    moss = np.maximum(moss, 0.55 * n.step(0.5, 0.05, house + 0.15 * middle))
    basin = np.abs(np.hypot(x - p.FOUNTAIN[0], z - p.FOUNTAIN[1]) - 2.0)
    moss = np.maximum(moss, 0.6 * n.step(0.5, 0.05, basin + 0.15 * middle))
    moss = moss * n.step(-0.9, 0.9, middle + 0.5 * wide)
    moss = np.maximum(moss, 0.34 * n.step(0.8, 2.3, 0.8 * wide + 0.6 * middle)) * (1.0 - green)

    # Dust on the slabs, sand carried out of the playground; the grass wears
    # thin where children play and people cut the corner.
    sand = 0.2 + 0.1 * wide + 0.09 * middle + 0.28 * n.step(1.2, 0.2, cage + 0.3 * middle)
    pit = np.maximum(np.maximum(p.SAND[0] - x, x - p.SAND[1]), np.maximum(far - z, z - near))
    sand = np.maximum(sand, n.step(1.6, -0.4, pit + 0.4 * middle + 0.3 * wide) * 0.85)
    table = np.hypot((x - 6.3) / 2.5, (z + 17.9) / 1.6)
    bare = n.step(1.25, 2.3, 0.7 * wide + 0.8 * middle) * 0.6
    bare = np.maximum(bare, 0.9 * n.step(1.25, 0.6, table + 0.14 * middle))
    way = np.maximum(away - p.WAY, 0.0)
    there = n.step(1.0, 0.0, way + 0.25 * middle) * (z < near) * (z > far)
    bare = np.maximum(bare, 0.6 * there)
    # A short cut over the lawn to the gap in the hedge.
    cut = np.abs(x + 10.6 + 0.6 * np.sin(z * 0.9)) * (z < near) * (z > far) + 9.0 * ~((z < near) & (z > far))
    bare = np.maximum(bare, 0.85 * n.step(0.75, 0.25, cut + 0.12 * middle))
    sand = np.where(grass, bare, sand)
    street = (z < p.FAR) & (z > p.CURB) | (z > p.NEAR) & (z < p.NEAR + p.STREET)
    street |= (away > p.EAST) & (away < p.EAST + p.STREET)
    sand = np.where(street, 0.4 * sand, sand)
    sand = sand * (1.0 - n.step(0.1, 0.5, water))

    # Tracks of wheels, oil where cars stand, gum and soot on the pavement.
    dark = 0.24 * n.step(0.2, 2.0, 0.6 * wide + 0.7 * middle)
    for at, along in ((p.FAR - p.STREET / 2, z), (p.NEAR + p.STREET / 2, z), (p.EAST + p.STREET / 2, away)):
        for wheel in (-2.3, -0.8, 0.8, 2.3):
            track = np.abs(along - at - wheel) + 0.05 * middle
            dark = np.maximum(dark, 0.22 * n.step(0.3, 0.05, track))
    rng = np.random.default_rng(6)
    for _ in range(16):
        px = rng.uniform(-29.0, 29.0)
        pz = p.FAR - 1.3 if rng.random() < 0.5 else p.CURB + 1.3
        spot = np.hypot(x - px, z - pz) + 0.2 * middle + 0.1 * fine
        dark = np.maximum(dark, rng.uniform(0.3, 0.55) * n.step(0.55, 0.1, spot))
    for _ in range(90):
        px, pz = rng.uniform(-30.0, 30.0), rng.uniform(p.FAR_FRONT + 0.4, p.CURB - 0.2)
        dark = np.maximum(dark, 0.3 * n.step(0.09, 0.03, np.hypot(x - px, z - pz)))
    dark = dark * (1.0 - 0.6 * green)
    return np.clip(np.stack([water, moss, sand, np.clip(1.0 - dark, 0.1, 1.0)], -1), 0.0, 1.0)
