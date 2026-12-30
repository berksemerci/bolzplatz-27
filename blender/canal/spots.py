# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything at the canal is, in the axes of the game: x along the
pitch, y up, z towards the camera, in metres. Imported by the other scripts;
the few numbers the game needs too are repeated in canal_models.gd."""

## Half size of the cage with its fence.
CAGE_X, CAGE_Z = 23.14, 13.14
## The edges of the two banks and the height of the water between them.
EDGE, FAR_EDGE = -21.14, -32.14
WATER = -0.95
## The paving lies this much under the pitch.
GROUND = -0.03
## The island ends here to both sides; past it a street crosses the canal.
ISLAND = 31.0
STREET = (31.0, 38.4)
## Where the houses at both ends stand.
SIDE_FRONT = 41.2
## The street on the near side, and the houses behind it.
NEAR_STREET = (19.2, 26.2)
NEAR_FRONT = 28.8
## The fronts of the houses on the other bank.
FAR_FRONT = -38.8
## Behind the cage, from the fence to the water: slabs, grass, gravel.
VERGE = (-18.1, -15.5)
## Ways through the grass, from x to x.
WAYS = ((-14.6, -12.2), (6.2, 8.4))
## The lawns at the ends of the cage: x and z.
LAWN_X, LAWN_Z = (25.4, 29.0), (-11.6, 11.4)
## How far one sees along the canal.
REACH = 150.0
## The part of the ground the map of its wear covers: x, z, width, depth.
WEAR = (-64.0, -39.0, 128.0, 60.0)
## The part of the water the map of its shores covers: x, z, width, depth.
BASIN = (-64.0, -33.0, 128.0, 12.6)
## The middle of the bridge for people.
BRIDGE_X = -13.4


def rise(z):
    """How high a street is where it goes over the canal."""
    import math
    t = abs(z - (EDGE + FAR_EDGE) / 2) / 12.0
    return 1.15 * math.cos(min(t, 1.0) * math.pi / 2) ** 2
