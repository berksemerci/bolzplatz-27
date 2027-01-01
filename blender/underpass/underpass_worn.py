# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints what years of use have left on the ground below the bridge: R
puddles, G moss, B sand and dust, A stains (1 is clean), seen from above.
Imported by build.py."""
import numpy as np

import noise as n
import underpass_plan as p

ACROSS = 2048
## Puddles in the open, of the usual kind: x, z, half their length and width.
SHALLOW = [(-6.0, -16.6, 1.4, 0.4), (14.5, -15.4, 1.1, 0.35), (-27.0, 5.0, 0.7, 1.9), (27.4, -6.0, 0.6, 1.5),
           (-35.0, 2.0, 0.5, 2.6),
           (34.0, 7.0, 0.6, 2.2), (-15.0, 14.4, 1.8, 0.4), (10.0, 14.6, 1.4, 0.4), (-33.0, -12.0, 0.9, 1.6),
           (36.4, -15.0, 0.6, 1.9)]


def paint():
    x0, z0, width, depth = p.WEAR
    down = round(ACROSS * depth / width)
    metre = ACROSS / width
    z, x = np.mgrid[0:down, 0:ACROSS].astype(np.float64)
    x, z = (x + 0.5) / metre + x0, (z + 0.5) / metre + z0

    def field(seed, low, high=None, fall=0.9):
        return n.fractal(ACROSS, seed, low, high, fall)[:down]

    wide, middle, fine = field(911, 6, 60), field(912, 20, 200, 0.8), field(913, 80, None, 0.6)
    away = np.abs(x)
    cage = np.maximum(away - p.CAGE_X, np.abs(z) - p.CAGE_Z)
    below = n.step(-0.3, 0.3, p.FRONT - z) * n.step(-0.3, 0.3, z - p.BACK)

    # Around the deep puddles the ground is wet, and along the drip of the
    # deck.
    water = np.zeros_like(x)
    for px, pz, a, c in p.PUDDLES:
        turn = np.arctan2(-(z - pz) / c, (x - px) / a)
        r = 1.0 + 0.16 * np.sin(2 * turn + px) + 0.1 * np.sin(3 * turn + pz * 1.7) + 0.06 * np.sin(5 * turn + px * 2.1)
        d = np.hypot((x - px) / a, (z - pz) / c) / r + 0.07 * middle + 0.03 * fine
        water = np.maximum(water, n.step(1.5, 1.05, d) * 0.4)
    for px, pz, a, c in SHALLOW:
        d = np.hypot((x - px) / a, (z - pz) / c) + 0.2 * middle + 0.12 * wide + 0.05 * fine
        water = np.maximum(water, n.step(1.3, 0.55, d))
    drip = np.abs(z - p.FRONT - 0.1) + 0.25 * middle + 0.15 * wide
    water = np.maximum(water, 0.4 * n.step(0.9, 0.1, drip))
    water = np.maximum(water, 0.18 * n.step(1.0, 2.2, wide + 0.3 * middle))

    moss = 0.75 * n.step(0.8, 0.05, cage + 0.25 * middle)
    moss = np.maximum(moss, 0.6 * n.step(0.8, 0.05, np.abs(z - p.WALL) + 0.2 * middle))
    moss = moss * n.step(-0.9, 0.9, middle + 0.5 * wide)
    moss = np.maximum(moss, 0.44 * n.step(0.7, 2.3, 0.8 * wide + 0.6 * middle) * (1.0 - 0.8 * below))

    # Dust lies where no rain comes, and is trodden away on the ways.
    sand = 0.2 - 0.08 * below + (0.12 * wide + 0.1 * middle) * (1.0 - 0.65 * below) + 0.3 * n.step(1.2, 0.2,
                                                                                                   cage + 0.3 * middle)
    for px in p.PIERS:
        for pz in p.ROWS:
            near = np.hypot(np.maximum(np.abs(x - px) - 1.0, 0.0), np.maximum(np.abs(z - pz) - 0.8, 0.0))
            sand = np.maximum(sand, (0.56 + 0.1 * middle) * n.step(0.7, 0.05, near + 0.15 * middle) * below)
    sand = np.clip(sand + 0.1 * below * n.step(0.0, 2.4, wide), 0.0, 1.0)

    dark = np.zeros_like(x)
    # Oil where cars stand and before the workshop, tyres on the way in.
    rng = np.random.default_rng(91)
    for _ in range(90):
        px, pz = rng.uniform(-44.0, 44.0), rng.uniform(p.BACK, p.FRONT)
        r = rng.uniform(0.1, 0.5)
        dark = np.maximum(dark, 0.45 * n.step(1.2, 0.4, np.hypot(x - px, (z - pz) * 1.3) / r + 0.3 * middle))
    for px in (19.0, 25.9, -27.6, -24.0, -20.4):
        dark = np.maximum(dark, 0.5 * n.step(1.5, 0.3, np.hypot(x - px, (z + 29.6) * 0.8) + 0.35 * middle))
    for px in (8.6, 10.2):
        line = np.abs(x - px - 0.5 * np.sin((z + 33.0) * 0.22)) + 0.05 * middle
        dark = np.maximum(dark, 0.3 * n.step(0.22, 0.08, line) * (z < -20.0) * (z > -33.6))
    # Drops of chewing gum and paint on the slabs.
    spots = n.step(2.6, 3.1, fine + 0.3 * middle)
    dark = np.maximum(dark, 0.3 * spots)
    dark = np.maximum(dark, 0.18 * n.step(0.2, 1.8, wide + 0.5 * middle))
    dark = np.maximum(dark, 0.22 * n.step(0.5, 0.1, cage))
    clean = 1.0 - np.clip(dark, 0.0, 0.85)
    return np.stack([np.clip(q, 0.0, 1.0) for q in (water, moss, sand, clean)], -1)
