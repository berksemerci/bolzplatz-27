# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything in the streets of terraced houses is, in the axes of the
game: x along the pitch, y up, z towards the camera, in metres. Imported by
the other scripts; the few numbers the game needs too are repeated in
terraces_models.gd."""

## Half size of the cage with its fence.
CAGE_X, CAGE_Z = 23.14, 13.14
## The green the cage stands on: half its length, its far and its near edge.
EAST, FAR, NEAR = 31.14, -21.14, 19.14
STREET, PAVEMENT, GARDEN = 7.0, 2.2, 1.6
## The paving lies this much under the pitch, the streets a little deeper.
GROUND, ROAD = -0.03, -0.1
## The fronts of the houses across the three streets one sees, and of those
## behind the camera.
FAR_FRONT = FAR - STREET - PAVEMENT - GARDEN
NEAR_FRONT = NEAR + STREET + PAVEMENT + GARDEN
SIDE_FRONT = EAST + STREET + PAVEMENT + GARDEN
## How deep houses are, their gardens, and the alley between two rows.
DEEP, YARD, ALLEY = 8.0, 8.0, 3.0
## The rows end here at a street, begin again there, and end.
INNER, BEYOND, OUTER = EAST - PAVEMENT, EAST + STREET + PAVEMENT, 77.0
## The plot in the far row that is left free: a mill or an old tree has it.
PLOT = (-INNER, -14.4)
PLOT_BACK = FAR_FRONT - DEEP - YARD
## Its middle, where the game puts one or the other.
MILL = (-21.7, -39.4)
## The rows behind the first one and across the next street.
SECOND = FAR_FRONT - 2 * DEEP - 2 * YARD - ALLEY
THIRD = SECOND - 2 * (GARDEN + PAVEMENT) - STREET
SECOND_NEAR = NEAR_FRONT + 2 * DEEP + 2 * YARD + ALLEY
SECOND_SIDE = SIDE_FRONT + 2 * DEEP + 17.0
## The lawns of the green: x0, x1, z0, z1, on the right; the left has the same.
LAWNS = ((2.9, 29.9, -20.4, -16.4), (25.1, 29.9, -11.6, 11.8), (2.9, 29.9, 15.5, 18.4))
## Low walls along the streets: how far they stand inside the green, and how
## wide the ways between them are.
WALL_IN, GAPS = 0.38, 2.3
## The part of the ground that one chart of light covers: x0, x1, z0, z1.
LIT = (-EAST, EAST, PLOT_BACK, NEAR)
## The part of the ground the map of its wear covers: x, z, width, depth.
WEAR = (-64.0, -49.0, 128.0, 80.0)
