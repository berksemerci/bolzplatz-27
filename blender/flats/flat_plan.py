# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything between the blocks of flats is, in the axes of the game:
x along the pitch, y up, z towards the camera, in metres. Imported by the
other scripts; the few numbers the game needs too are repeated in
flats_models.gd."""

## Half size of the cage with its fence.
CAGE_X, CAGE_Z = 23.14, 13.14
## The island the cage stands on: half its length, its far and its near edge.
EAST, FAR, NEAR = 31.14, -21.14, 19.14
STREET = 7.0
## The pavement under the far row is wide enough for tables and crates.
FAR_WALK, WALK = 4.4, 3.0
## The paving lies this much under the pitch, the streets a little deeper.
GROUND, ROAD, KERB = -0.03, -0.1, 0.03
CURB = FAR - STREET
FAR_FRONT = CURB - FAR_WALK
NEAR_FRONT = NEAR + STREET + WALK
SIDE_FRONT = EAST + STREET + WALK
## How deep the houses are.
DEEP = 11.0
## The rows end here at a street, begin again there, and end.
INNER, BEYOND, OUTER = EAST - 2.24, EAST + STREET + WALK, 84.0
## The square in the far row: from the street at the left to the first house,
## and the front of the houses that close it.
SQUARE = (-INNER, -15.6)
SQUARE_BACK = -57.0
## Its middle, where an old tree stands, or what the ground has as a landmark.
MIDDLE = (-22.4, -45.6)
FOUNTAIN = (-22.6, -36.2)
## The houses behind the yards of the far row.
YARD_BACK = -57.0
## The strip between the path behind the far fence and the kerb: z0, z1.
STRIP = (-20.35, -15.5)
## What lies in it from left to right.
SAND = (-30.0, -19.6)
LAWNS = ((-18.3, -2.8), (2.8, 12.6))
PLAZA = (12.6, 23.4)
CORNER = (23.9, 30.4)
## The way from the cage to the zebra crossing.
WAY = 2.8
## The lawns at both ends and along the near side: x0, x1, z0, z1 at the right.
END_LAWN = (25.2, 30.2, -11.4, 11.6)
NEAR_LAWN = (2.4, 30.2, 15.4, 18.5)
## The newspaper kiosk.
KIOSK = (18.4, -18.35)
## Where a zebra crossing leads to the shops.
ZEBRA = (-1.9, 1.9)
## The part of the ground that one chart of light covers: x0, x1, z0, z1.
LIT = (-EAST, EAST, SQUARE_BACK, NEAR)
## The part of the ground the map of its wear covers: x, z, width, depth.
WEAR = (-64.0, -60.0, 128.0, 90.0)
