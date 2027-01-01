# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints what a season has left on the ground of the allotments: R puddles, G
moss, B sand and worn grass, A stains (1 is clean), seen from above. Imported
by build.py."""
import numpy as np

import noise as n
import plots as p

ACROSS = 2048
## Puddles: x, z, half their length and width.
PUDDLES = [(-18.0, -14.6, 1.5, 0.4), (6.0, -14.5, 1.3, 0.35), (24.6, 5.0, 0.4, 1.5), (-24.6, -4.0, 0.4, 1.6),
           (-12.0, -34.6, 2.1, 0.45),
           (8.0, -33.8, 1.6, 0.4), (30.0, -34.7, 1.9, 0.4), (14.0, -40.0, 1.6, 0.8), (35.0, -3.0, 1.7, 0.6),
           (39.0, 4.0, 1.2, 0.5),
           (-9.0, 28.0, 2.0, 0.4), (16.0, 28.8, 1.7, 0.4)]


def paint():
    x0, z0, width, depth = p.WEAR
    metre = ACROSS / width
    z, x = np.mgrid[0:ACROSS, 0:ACROSS].astype(np.float64)
    x, z = (x + 0.5) / metre + x0, (z + 0.5) / metre + z0

    def field(seed, low, high=None, fall=0.9):
        return n.fractal(ACROSS, seed, low, high, fall)

    wide, middle, fine = field(711, 6, 60), field(712, 20, 200, 0.8), field(713, 80, None, 0.6)
    cage = np.maximum(np.abs(x) - p.CAGE_X, np.abs(z) - p.CAGE_Z)
    hard, near = np.zeros_like(x), np.full_like(x, 9.0)
    for way in p.WAYS:
        d = p.beyond(way, x, z)
        hard = np.maximum(hard, n.step(0.05, -0.05, d))
        near = np.minimum(near, d)
    dug = np.zeros_like(x)
    for bed in (*p.BEDS, *p.BARE):
        dug = np.maximum(dug, n.step(0.03, -0.03, p.beyond(bed, x, z)))

    water = np.zeros_like(x)
    for px, pz, a, c in PUDDLES:
        d = np.hypot((x - px) / a, (z - pz) / c) + 0.2 * middle + 0.12 * wide + 0.05 * fine
        water = np.maximum(water, n.step(1.3, 0.55, d))
    # Wheels have left two tracks in the lanes, and rain stands in them.
    tracks = np.zeros_like(x)
    for low, high in (p.LANE, p.NEAR_LANE):
        m = (low + high) / 2
        tracks = np.maximum(tracks, n.step(0.34, 0.12, np.abs(np.abs(z - m) - 0.72) + 0.06 * middle))
    water = np.maximum(water, 0.3 * tracks * n.step(0.7, 1.6, wide)) * (1.0 - dug)

    moss = 0.7 * n.step(0.8, 0.05, cage + 0.25 * middle) * n.step(-0.9, 0.9, middle + 0.5 * wide)
    # Grass stands between the tracks and creeps in from the edges.
    for low, high in (p.LANE, p.NEAR_LANE):
        m = (low + high) / 2
        moss = np.maximum(moss, 0.95 * n.step(0.42, 0.2, np.abs(z - m) + 0.12 * middle + 0.05 * fine))
    moss = np.maximum(moss, 0.75 * hard * n.step(-0.34, -0.06, near + 0.1 * middle))
    moss *= 1.0 - dug

    sand = (0.22 + 0.12 * wide + 0.1 * middle + 0.3 * tracks) * hard
    bare = 0.6 * n.step(0.55, 0.0, near + 0.16 * middle + 0.06 * fine)
    # Around sheds and gates the grass has gone.
    for gx, gz in p.SHEDS:
        bare = np.maximum(bare, 0.6 * n.step(1.5, 0.5, np.hypot((x - gx) / 2.2, (z - gz - 0.8) / 1.1) + 0.35 * middle))
    for cx, cz, r in ((7.5, -23.4, 2.1), (2.1, -22.4, 1.4), (-25.0, -26.4, 1.8), (15.0, -25.0, 1.7), (30.0, 0.0, 1.5),
                      (22.6, -28.6, 1.9)):
        bare = np.maximum(bare, 0.55 * n.step(1.5, 0.5, np.hypot(x - cx, z - cz) / r + 0.4 * middle))
    bare = np.maximum(bare, 0.5 * n.step(1.2, 2.3, 0.7 * wide + 0.8 * middle))
    sand = np.where(hard > 0.5, sand, bare * (1.0 - dug)) * (1.0 - n.step(0.1, 0.5, water))

    dark = 0.2 * n.step(0.2, 2.0, 0.6 * wide + 0.7 * middle) * (0.4 + 0.6 * hard)
    # Beds: dark where somebody has watered them, and rows drawn with a rake.
    dark = np.maximum(dark, dug * (0.14 + 0.3 * n.step(-0.4, 1.3, wide + 0.6 * middle)
                                   + 0.16 * n.step(-0.2, 0.6, np.sin(z * 2 * np.pi / 0.3 + 0.5 * middle))))
    return np.clip(np.stack([water, moss, sand, np.clip(1.0 - dark, 0.1, 1.0)], -1), 0.0, 1.0)
