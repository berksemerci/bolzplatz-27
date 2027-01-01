# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints what years of use have left on the schoolyard: R puddles, G moss, B
sand and dust, A stains (1 is clean), seen from above. Imported by build.py."""
import numpy as np

import noise as n
import school_plan as p

ACROSS = 2048

## Puddles: x, z, half their length and width.
PUDDLES = [(-12.4, -25.0, 1.7, 0.7), (14.0, -23.4, 1.5, 0.5), (-27.6, 1.0, 0.8, 1.7), (-25.2, -9.0, 0.5, 1.4),
           (-9.0, 14.6, 1.9, 0.5),
           (13.0, 14.4, 1.6, 0.4), (33.0, -6.0, 0.4, 2.3), (36.9, -20.0, 0.4, 2.0), (4.9, -23.4, 0.5, 0.4)]


def paint():
    x0, z0, width, depth = p.WEAR
    down = round(ACROSS * depth / width)
    metre = ACROSS / width
    z, x = np.mgrid[0:down, 0:ACROSS].astype(np.float64)
    x, z = (x + 0.5) / metre + x0, (z + 0.5) / metre + z0

    def field(seed, low, high=None, fall=0.9):
        return n.fractal(ACROSS, seed, low, high, fall)[:down]

    def inside(box):
        return (x > box[0]) & (x < box[1]) & (z > box[2]) & (z < box[3])

    def outside(box):
        return np.maximum(np.maximum(box[0] - x, x - box[1]), np.maximum(box[2] - z, z - box[3]))

    wide, middle, fine = field(901, 6, 60), field(902, 20, 200, 0.8), field(903, 80, None, 0.6)
    cage = np.maximum(np.abs(x) - p.CAGE_X, np.abs(z) - p.CAGE_Z)
    nx0, nx1, nz0, _ = p.NEAR_LAWN
    grass = inside(p.END_LAWN) | (np.abs(x) > nx0) & (np.abs(x) < nx1) & (z > nz0) & (z < p.NEAR)
    grass |= inside((p.LIT[0], p.WING[0], p.LIT[2], p.FRONT)) | inside((p.LIT[0], p.WALKWAY[1], p.FRONT, p.WALKWAY[2]))
    grass |= inside((p.GABLE[1], p.EAST, p.LIT[2], p.GARDEN[2]))
    grass |= inside((p.FIELD[0] + 4, p.FIELD[1] - 4, p.FIELD[2] + 3.6, p.FIELD[3] - 3.6))
    soil = inside(p.GARDEN) | inside(p.SAND)
    green = n.blur(np.pad((grass | soil).astype(float), ((0, ACROSS - down), (0, 0))), 1.5)[:down]

    water = np.zeros_like(x)
    for px, pz, a, b in PUDDLES:
        d = np.hypot((x - px) / a, (z - pz) / b) + 0.2 * middle + 0.12 * wide + 0.05 * fine
        water = np.maximum(water, n.step(1.3, 0.55, d))
    water = np.maximum(water, 0.18 * n.step(1.0, 2.2, wide + 0.3 * middle)) * (1.0 - green)

    # Moss lives under the fence, by the walls and around the old tree.
    moss = 0.7 * n.step(0.8, 0.05, cage + 0.25 * middle)
    walls = np.minimum(np.abs(outside(p.GYM)), np.where(z < -14.0, np.abs(x - p.EAST), 9.0))
    front = np.where((x > p.GABLE[0]) & (x < p.GABLE[1]), np.abs(z - p.GABLE_FRONT), np.abs(z - p.FRONT - 1.3))
    walls = np.minimum(walls, np.where((x > p.WING[0]) & (x < p.GABLE[1]), front, 9.0))
    moss = np.maximum(moss, 0.55 * n.step(0.5, 0.05, walls + 0.15 * middle))
    moss = moss * n.step(-0.9, 0.9, middle + 0.5 * wide)
    moss = np.maximum(moss, 0.3 * n.step(0.8, 2.3, 0.8 * wide + 0.6 * middle)) * (1.0 - green)

    # Sand carried out of the pit on a hundred shoes, dust along the fence;
    # the lawns wear thin where everybody takes the short way.
    sand = 0.12 + 0.08 * wide + 0.09 * middle + 0.26 * n.step(1.2, 0.2, cage + 0.3 * middle)
    sand = np.maximum(sand, n.step(1.9, -0.4, outside(p.SAND) + 0.4 * middle + 0.3 * wide) * 0.8)
    bare = n.step(1.25, 2.3, 0.7 * wide + 0.8 * middle) * 0.6
    cut = np.hypot(np.abs(x) - 3.0, z - 16.0)
    bare = np.maximum(bare, 0.8 * n.step(1.4, 0.5, cut + 0.3 * middle))
    bare = np.maximum(bare, 0.85 * n.step(0.8, 0.3, np.abs(z - 3.6) + 0.12 * middle + 9.0 * (x < p.END_LAWN[0])))
    for s in (-1, 1):
        mouth = np.hypot(x - s * (p.FIELD[1] - 8.5), (z - (p.FIELD[2] + p.FIELD[3]) / 2) * 0.7)
        bare = np.maximum(bare, 0.9 * n.step(2.6, 0.8, mouth + 0.6 * middle))
    sand = np.where(grass, bare, sand)
    street = (x > p.EAST) & (x < p.EAST + p.STREET) | (z > p.NEAR) & (z < p.NEAR + p.STREET)
    sand = np.where(street, 0.4 * sand, sand)
    sand = np.where(soil, 0.35, sand) * (1.0 - n.step(0.1, 0.5, water))

    # Old patches in the concrete, tracks of tyres, spots of gum and ice cream.
    dark = 0.22 * n.step(0.2, 2.0, 0.6 * wide + 0.7 * middle)
    rng = np.random.default_rng(6)
    for _ in range(13):
        px, pz = rng.uniform(-14.0, 21.0), rng.uniform(-25.0, -14.0)
        a, b = rng.uniform(0.5, 1.5), rng.uniform(0.35, 0.9)
        patch = np.maximum(np.abs(x - px) - a, np.abs(z - pz) - b) + 0.03 * middle
        dark = np.maximum(dark, rng.uniform(0.2, 0.34) * n.step(0.06, 0.0, patch))
        seam = np.abs(patch)
        dark = np.maximum(dark, 0.45 * n.step(0.05, 0.015, seam))
    for along, at in ((x, p.EAST + p.STREET / 2), (z, p.NEAR + p.STREET / 2)):
        for wheel in (-2.3, -0.8, 0.8, 2.3):
            track = np.abs(along - at - wheel) + 0.05 * middle
            dark = np.maximum(dark, 0.22 * n.step(0.3, 0.05, track) * street)
    for _ in range(110):
        px, pz = rng.uniform(-30.0, 22.0), rng.uniform(-28.0, -13.4)
        dark = np.maximum(dark, 0.28 * n.step(0.09, 0.03, np.hypot(x - px, z - pz)))
    dark = dark * (1.0 - 0.6 * green)
    return np.clip(np.stack([water, moss, sand, np.clip(1.0 - dark, 0.1, 1.0)], -1), 0.0, 1.0)
