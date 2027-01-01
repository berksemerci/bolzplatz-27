# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints what years of work have left on the yard: R puddles, G moss, B sand
and dust, A stains (1 is clean), seen from above. Imported by build.py."""
import numpy as np

import noise as n
import works_plan as p

ACROSS = 2048

## Puddles: x, z, half their length and width.
PUDDLES = [(-10.5, -24.6, 2.6, 0.5), (3.6, -27.0, 1.9, 0.42), (13.0, -23.2, 2.2, 0.36), (-19.0, -25.6, 1.5, 0.5),
           (-2.0, -16.4, 1.3, 0.45), (6.4, -15.8, 1.0, 0.4), (-25.4, -34.6, 0.6, 1.8), (26.2, -24.0, 1.6, 0.6),
           (25.4, -5.0, 0.6, 1.7), (-25.0, 4.0, 0.55, 1.6), (34.0, 7.4, 1.4, 0.9), (-36.6, -0.6, 2.4, 0.5),
           (-8.0, 14.4, 1.6, 0.42), (14.0, 14.3, 1.4, 0.4), (31.0, -27.4, 1.8, 0.5), (-36.0, -25.0, 2.0, 0.5)]
## Where oil has dripped: x, z, how wide.
OIL = [(18.6, -25.4, 1.5), (16.2, -25.5, 0.8), (10.4, -26.4, 1.0), (-6.75, -23.4, 0.9), (-15.9, -28.2, 0.9),
       (33.0, 1.2, 1.0), (30.0, -25.2, 0.8), (-33.0, -23.8, 0.7)]


def paint():
    x0, z0, width, depth = p.WEAR
    down = round(ACROSS * depth / width)
    metre = ACROSS / width
    z, x = np.mgrid[0:down, 0:ACROSS].astype(np.float64)
    x, z = (x + 0.5) / metre + x0, (z + 0.5) / metre + z0

    def field(seed, low, high=None, fall=0.9):
        return n.fractal(ACROSS, seed, low, high, fall)[:down]

    wide, middle, fine = field(811, 6, 60), field(812, 20, 200, 0.8), field(813, 80, None, 0.6)
    away = np.abs(x)
    cage = np.maximum(away - p.CAGE_X, np.abs(z) - p.CAGE_Z)
    grass = (z > 15.6) & (z < p.NEAR) & (away < 31.0)
    green = n.blur(np.pad(grass.astype(float), ((0, ACROSS - down), (0, 0))), 1.5)[:down]
    lane = (z < p.SETTS[1]) & (z > p.SETTS[0])

    water = np.zeros_like(x)
    for px, pz, a, c in PUDDLES:
        d = np.hypot((x - px) / a, (z - pz) / c) + 0.2 * middle + 0.12 * wide + 0.05 * fine
        water = np.maximum(water, n.step(1.3, 0.55, d))
    water = np.maximum(water, 0.22 * n.step(1.0, 2.2, wide + 0.3 * middle)) * (1.0 - green)
    # Water stands in the grooves of the rails.
    for s in (-1, 1):
        groove = np.abs(z - p.TRACK - s * p.GAUGE / 2) + 0.04 * middle
        water = np.maximum(water, 0.4 * n.step(0.12, 0.03, groove) * n.step(-0.4, 0.8, wide))

    moss = 0.7 * n.step(0.8, 0.05, cage + 0.25 * middle)
    for edge in (np.abs(z - p.FRONT), np.abs(away - p.SIDE), np.abs(z - p.SETTS[1]), np.abs(z - 15.6),
                 np.abs(z - p.NEAR)):
        moss = np.maximum(moss, 0.7 * n.step(0.6, 0.1, edge + 0.2 * middle))
    moss = moss * n.step(-0.8, 0.9, middle + 0.5 * wide)
    moss = np.maximum(moss, 0.4 * n.step(0.7, 2.2, 0.8 * wide + 0.6 * middle)) * (1.0 - green)

    # Dust lies where nobody drives.
    sand = 0.26 + 0.14 * wide + 0.12 * middle + 0.3 * n.step(1.2, 0.2, cage + 0.3 * middle)
    street = (z > p.NEAR + 0.2)
    sand = np.where(lane, 0.6 * sand, np.where(street, 0.3 * sand, sand))
    bare = n.step(1.0, 2.2, 0.7 * wide + 0.8 * middle) * 0.62
    walked = n.step(0.9, 0.1, np.abs(z - 16.4) + 0.3 * middle) * 0.6
    sand = np.where(grass, np.maximum(bare, walked), sand)
    sand = sand * (1.0 - n.step(0.1, 0.5, water))

    # Coal dust along the track, tracks of wheels, oil under what drives.
    dark = 0.26 * n.step(0.2, 2.0, 0.6 * wide + 0.7 * middle)
    dark = np.maximum(dark, 0.34 * n.step(1.1, 0.2, np.abs(z - p.TRACK) + 0.25 * middle))
    for at, along, there in ((-25.4, z, lane), (-27.2, z, lane), (-25.3, x, z < p.SETTS[1]), (-0.6, z, x < -24.0)):
        for wheel in (-0.85, 0.85):
            track = np.abs(along - at - wheel) + 0.06 * middle
            dark = np.maximum(dark, 0.26 * n.step(0.32, 0.05, track) * there)
    for px, pz, size in OIL:
        spot = np.hypot(x - px, (z - pz) * 1.3) / size + 0.3 * middle + 0.12 * fine
        dark = np.maximum(dark, 0.62 * n.step(0.85, 0.15, spot))
    for px in (-15.9, -6.75):
        sill = np.hypot((x - px) / 2.0, (z - p.FRONT) / 1.6) + 0.2 * middle
        dark = np.maximum(dark, 0.4 * n.step(1.2, 0.3, sill))
    dark = dark * (1.0 - 0.7 * green)
    return np.clip(np.stack([water, moss, sand, np.clip(1.0 - dark, 0.1, 1.0)], -1), 0.0, 1.0)
