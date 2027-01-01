# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints what years of walks have left in the park: R puddles, G moss, B
sand and worn grass, A stains (1 is clean), seen from above. Imported by
build.py."""
import numpy as np

import noise as n
import walks as w

ACROSS = 2048
## Worked out at a quarter of the size: lines are far from every pixel.
COARSE = 4

## Puddles: x, z, half their length and width.
PUDDLES = [(-17.0, -15.0, 1.5, 0.45), (7.4, -15.2, 1.3, 0.4), (21.4, -20.4, 0.5, 1.1), (-29.6, -35.6, 1.6, 0.5),
           (13.0, -38.4, 1.5, 0.5), (24.9, 5.0, 0.5, 1.5), (-24.9, -4.0, 0.5, 1.7), (34.0, 3.4, 1.4, 0.5),
           (-35.0, -4.6, 1.5, 0.5), (-8.0, 14.9, 1.7, 0.4), (14.0, 15.0, 1.5, 0.4), (24.6, -45.0, 0.6, 1.6),
           (4.6, -33.8, 0.9, 0.35)]


def paint():
    x0, z0, width, depth = w.WEAR
    down = round(ACROSS * depth / width)
    metre = ACROSS / width
    z, x = np.mgrid[0:down, 0:ACROSS].astype(np.float64)
    x, z = (x + 0.5) / metre + x0, (z + 0.5) / metre + z0
    small_x, small_z = x[COARSE // 2::COARSE, COARSE // 2::COARSE], z[COARSE // 2::COARSE, COARSE // 2::COARSE]

    def large(field):
        """A field of distances brought back to the full size."""
        j = np.clip((np.arange(down) + 0.5) / COARSE - 0.5, 0, field.shape[0] - 1.001)
        i = np.clip((np.arange(ACROSS) + 0.5) / COARSE - 0.5, 0, field.shape[1] - 1.001)
        a, b = j.astype(int)[:, None], i.astype(int)[None, :]
        v, u = (j[:, None] - a), (i[None, :] - b)
        return (field[a, b] * (1 - u) + field[a, b + 1] * u) * (1 - v) \
            + (field[a + 1, b] * (1 - u) + field[a + 1, b + 1] * u) * v

    def field(seed, low, high=None, fall=0.9):
        return n.fractal(ACROSS, seed, low, high, fall)[:down]

    wide, middle, fine = field(701, 6, 60), field(702, 20, 200, 0.8), field(703, 80, None, 0.6)
    cage = np.maximum(np.abs(x) - w.CAGE_X, np.abs(z) - w.CAGE_Z)
    bank = large(w.away(w.BANK, small_x, small_z, True))
    # How far from the middle of a path, in halves of its width.
    path = np.full(small_x.shape, 9.0)
    for line, across in w.LINES:
        path = np.minimum(path, w.away(line, small_x, small_z) / (across / 2))
    path = large(path)
    plaza = np.hypot(x - w.BANDSTAND[0], z - w.BANDSTAND[1])
    ring = np.maximum(np.abs(x) - w.RING_X, np.abs(z) - w.RING_Z)
    gravel = (path < 1.0) | (ring < 0.0) | (plaza < w.PLAZA)
    hard = n.blur(np.pad(gravel.astype(float), ((0, max(0, ACROSS - down)), (0, 0)))[:ACROSS], 2.0)[:down]

    water = np.zeros_like(x)
    for px, pz, a, c in PUDDLES:
        d = np.hypot((x - px) / a, (z - pz) / c) + 0.2 * middle + 0.12 * wide + 0.05 * fine
        water = np.maximum(water, n.step(1.3, 0.55, d))
    water = np.maximum(water * hard, 0.16 * n.step(1.0, 2.2, wide + 0.3 * middle) * hard)

    moss = 0.7 * n.step(0.8, 0.05, cage + 0.25 * middle) * n.step(-0.9, 0.9, middle + 0.5 * wide)
    moss = np.maximum(moss, 0.55 * n.step(0.72, 1.02, path + 0.1 * middle) * (path < 1.0) * n.step(-0.4, 1.2, middle))
    moss = np.maximum(moss, 0.5 * n.step(0.9, 0.2, bank + 0.2 * middle))

    # The middle of the paths is trodden pale; grass thins out beside them,
    # around the old trees and where people cut a corner.
    sand = 0.25 + 0.1 * wide + 0.1 * middle + 0.35 * n.step(0.8, 0.2, path + 0.15 * middle)
    bare = 0.62 * n.step(1.28, 0.98, path + 0.1 * middle + 0.05 * fine)
    bare = np.maximum(bare, 0.5 * n.step(0.5, 0.0, ring + 0.2 * middle + 0.1 * fine))
    for tx, tz in w.OLD_TREES:
        bare = np.maximum(bare, 0.9 * n.step(2.4, 1.2, np.hypot(x - tx, z - tz) + 0.35 * middle))
    for cx, cz, r in ((1.4, -17.6, 2.3), (19.0, -18.4, 1.6), (-21.0, -31.8, 1.5), (26.4, -22.6, 1.7),
                      (-36.6, -29.6, 1.6)):
        bare = np.maximum(bare, 0.55 * n.step(1.5, 0.5, np.hypot(x - cx, z - cz) / r + 0.4 * middle))
    bare = np.maximum(bare, 0.4 * n.step(1.3, 2.4, 0.7 * wide + 0.8 * middle))
    sand = np.where(hard > 0.5, sand, bare) * (1.0 - n.step(0.1, 0.5, water))

    dark = 0.2 * n.step(0.2, 2.0, 0.6 * wide + 0.7 * middle) * (0.4 + 0.6 * hard)
    # The light and dark stripes a mower leaves on the lawns.
    stripe = n.step(-0.25, 0.25, np.sin((x * 0.5 + z * 0.87) * 2 * np.pi / 3.4) + 0.12 * middle)
    dark = np.maximum(dark, 0.16 * stripe * (1.0 - hard) * n.step(0.2, 1.4, ring))
    return np.clip(np.stack([water, moss, sand, np.clip(1.0 - dark, 0.1, 1.0)], -1), 0.0, 1.0)
