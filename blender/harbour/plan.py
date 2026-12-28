# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything in the harbour is, in the axes of the game: x along the
pitch, y up, z towards the camera, in metres. Imported by the other scripts;
the few numbers the game needs too are repeated in harbour_scenery.gd."""

## Half size of the cage with its fence.
CAGE_X, CAGE_Z = 23.14, 13.14
## The edge of the quay and the height of the water.
EDGE = -21.14
WATER = -0.95
## The paving lies this much under the pitch.
GROUND = -0.03
## The setts end here to both sides, and where the street on the near side is.
SETTS_X = 64.0
STREET, STREET_END, FRONT = 19.2, 26.4, 29.0
## The quay on the other side of the basin.
FAR_EDGE = -80.0
## The part of the water the map of its shores covers: x, z, width, depth.
BASIN = (-80.0, -81.0, 160.0, 61.0)
## How far there is anything to the sides.
REACH = 170.0
## The part of the ground the map of its wear covers: x, z, width, depth.
WEAR = (-64.0, -22.0, 128.0, 48.0)

## The sun as MatchLighting counts it: how high it stands and where it shines
## to, in degrees, by day and in the evening.
SUN = {"day": (40.0, -58.0), "evening": (16.0, -70.0)}

## Where players who were sent off stand to watch: nothing may be here.
WATCHING = [(-4.4, -14.34), (-3.2, -14.34), (3.2, -14.34), (4.4, -14.34)]
