# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints what years of use have left on the quay: R puddles, G moss, B sand
and dust, A stains (1 is clean), seen from above. Imported by textures.py."""
import numpy as np

import noise as n
import plan as p

ACROSS = 2048

## Puddles: x, z, half their length and width. Drops of oil: x, z, size.
PUDDLES = [(-9.6, -18.0, 1.9, 0.6), (4.6, -16.9, 1.3, 0.55), (13.2, -18.4, 2.4, 0.7),
           (-17.8, -17.2, 1.5, 0.7), (27.5, -12.5, 2.2, 1.3), (26.2, 4.5, 1.6, 2.6),
           (-26.6, -8.0, 1.3, 2.4), (-28.2, 7.5, 1.9, 1.5), (30.5, -18.4, 2.6, 0.7),
           (-36.0, -18.0, 3.0, 0.8), (6.0, 16.6, 2.4, 0.8), (-14.0, 17.2, 1.8, 0.6),
           (37.0, 1.0, 1.8, 2.5), (-30.5, 15.0, 2.2, 0.9)]
OIL = [(-3.0, -17.4, 0.7), (-3.9, -17.0, 0.35), (21.0, -17.2, 0.6), (29.5, -5.0, 0.9),
       (30.4, -4.2, 0.4), (-25.0, 1.5, 0.6), (10.5, -16.2, 0.45), (28.0, 11.0, 0.8)]


def paint():
    x0, z0, width, depth = p.WEAR
    down = round(ACROSS * depth / width)
    metre = ACROSS / width
    z, x = np.mgrid[0:down, 0:ACROSS].astype(np.float64)
    x = (x + 0.5) / metre + x0
    z = (z + 0.5) / metre + z0

    def field(seed, low, high=None, fall=0.9, stretch=(1.0, 1.0)):
        return n.fractal(ACROSS, seed, low, high, fall, stretch)[:down]

    wide = field(401, 6, 60)
    middle = field(402, 20, 200, 0.8)
    fine = field(403, 80, None, 0.6)
    edge = z - p.EDGE
    cage = np.maximum(np.abs(x) - p.CAGE_X, np.abs(z) - p.CAGE_Z)

    # Water stands in shallow hollows; around them the stones are damp.
    water = np.zeros_like(x)
    for px, pz, a, b in PUDDLES:
        d = np.hypot((x - px) / a, (z - pz) / b) + 0.2 * middle + 0.12 * wide + 0.05 * fine
        water = np.maximum(water, n.step(1.32, 0.55, d))
    water = np.maximum(water, 0.28 * n.step(0.9, 0.2, edge + 0.25 * middle))
    water = np.maximum(water, 0.24 * n.step(1.0, 2.2, wide + 0.3 * middle))

    # Moss lives where nobody walks: under the fence, along the edge, by the
    # rails.
    moss = 0.75 * n.step(1.15, 0.45, edge + 0.3 * middle)
    moss = np.maximum(moss, 0.7 * n.step(0.75, 0.05, cage + 0.22 * middle))
    moss = moss * n.step(-0.9, 0.9, middle + 0.5 * wide)
    moss = np.maximum(moss, 0.52 * n.step(0.5, 2.2, 0.8 * wide + 0.6 * middle))
    for rail in (-19.6, -15.7):
        near = n.step(0.34, 0.1, np.abs(z - rail) + 0.06 * middle)
        moss = np.maximum(moss, 0.5 * near * n.step(-0.3, 0.8, wide + 0.5 * middle))

    # Sand gathers along the boards and is worn away where carts go.
    sand = 0.38 + 0.13 * wide + 0.1 * middle
    sand = sand + 0.34 * n.step(1.3, 0.2, cage + 0.3 * middle)
    lane = np.exp(-((z + 17.7) / 0.8) ** 2) * (np.abs(x) < 60)
    sand = sand - 0.14 * lane
    sand = sand * (1.0 - n.step(0.1, 0.5, water))

    # Oil, rust along the rails, tyre marks, and years of dirt.
    dark = np.zeros_like(x)
    for ox, oz, size in OIL:
        d = np.hypot(x - ox, z - oz) / size + 0.25 * middle + 0.1 * fine
        dark = np.maximum(dark, 0.7 * n.step(1.1, 0.4, d))
    for rail in (-19.6, -15.7):
        dark = np.maximum(dark, 0.35 * n.step(0.3, 0.08, np.abs(z - rail) + 0.04 * middle))
    for bx, by, r in ((-27.0, 3.0, 14.0), (31.0, -2.0, 12.0)):
        for wheel in (0.0, 1.5):
            d = np.abs(np.hypot(x - bx - 16.0, z - by) - r - wheel) + 0.02 * middle
            dark = np.maximum(dark, 0.22 * n.step(0.16, 0.08, d) * n.step(-0.6, 0.9, middle))
    dark = np.maximum(dark, 0.26 * n.step(0.2, 2.0, 0.6 * wide + 0.7 * middle))
    out = np.stack([water, moss, sand, 1.0 - dark], -1)
    out[..., 3] = np.clip(out[..., 3], 0.1, 1.0)
    return np.clip(out, 0.0, 1.0)
