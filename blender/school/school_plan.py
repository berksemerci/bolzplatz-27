# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything around the schoolyard is, in the axes of the game: x along
the pitch, y up, z towards the camera, in metres. Imported by the other
scripts; the few numbers the game needs too are repeated in
school_models.gd."""

## Half size of the cage with its fence.
CAGE_X, CAGE_Z = 23.14, 13.14
## The school's land: its right edge and its near edge lie on streets.
EAST, NEAR = 31.14, 19.14
STREET, WALK = 7.0, 3.0
GROUND, ROAD, KERB = -0.03, -0.1, 0.03
NEAR_FRONT = NEAR + STREET + WALK
SIDE_FRONT = EAST + STREET + WALK
## The school: the plane of its front, its depth, the height of a storey and
## of the first floor above the yard.
FRONT, DEEP = -30.0, 10.5
STOREY, FOOT = 3.4, 0.45
## Its parts from left to right: two storeys of classrooms, the stairs behind
## glass, a pier with the clock, three storeys more, and the wing whose end
## carries the mosaic and stands further out.
WING = (-14.0, -1.0)
STAIRS = (-1.0, 3.4)
PIER = (3.4, 5.4)
HIGH = (5.4, 12.2)
GABLE = (12.2, 21.0)
GABLE_FRONT = -27.4
TOP = FOOT + 3 * STOREY + 0.3
WING_TOP = FOOT + 2 * STOREY + 0.3
## The mosaic on that end: x0, y0, x1, y1.
MOSAIC = (13.3, 1.75, 19.9, 8.15)
## The gym at the left: x0, x1, z0, z1 and its height.
GYM = (-46.5, -31.0, -26.0, 9.0)
GYM_TOP = 7.7
## The roof on posts from the gym to the school: x0, x1, z0, z1.
WALKWAY = (-31.0, -14.0, -27.6, -25.0)
## The yard: where the sand under the climbing frames lies, and the garden.
SAND = (-30.2, -15.4, -23.4, -15.6)
GARDEN = (22.2, 30.4, -28.0, -15.4)
## The lawn at the right end and along the near side.
END_LAWN = (24.9, 30.2, -11.6, 13.0)
NEAR_LAWN = (2.2, 23.0, 15.8, 18.2)
## The sports ground behind the school, and the houses that end it.
FIELD = (-30.0, 30.0, -60.0, -42.0)
BEHIND = -66.0
OUTER = 84.0
## Where a landmark stands, seen between gym and school.
MIDDLE = (-22.0, -45.0)
## The part of the ground that one chart of light covers: x0, x1, z0, z1.
LIT = (-31.0, EAST, FRONT - 12.0, NEAR)
## The part of the ground the map of its wear covers: x, z, width, depth.
WEAR = (-64.0, -66.0, 128.0, 96.0)
