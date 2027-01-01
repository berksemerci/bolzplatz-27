# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything in the works yard is, in the axes of the game: x along the
pitch, y up, z towards the camera, in metres. Imported by the other scripts;
the few numbers the game needs too are repeated in yard_models.gd."""

## Half size of the cage with its fence.
CAGE_X, CAGE_Z = 23.14, 13.14
## The paving lies this much under the pitch.
GROUND = -0.03
## Half the length of the yard, and the edge of its near side.
EAST, NEAR = 52.0, 19.4
## The narrow track: its middle, its gauge, and how far it runs.
TRACK, GAUGE = -21.3, 0.66
TRACK_X = (-43.0, 43.0)
## Where a wagon can be turned, and the door the track behind it leads to.
TURN = -6.75
## Setts lie between these around the track and in the lane.
SETTS = (-29.4, -20.1)
## The fronts of the workshops on the far side.
FRONT = -31.0
## From left to right: the shop with the saw-tooth roof, a lane into the yard
## behind, three gables, the store with its dock, an open corner, the forge.
SAW = (-51.0, -30.0)
LANE = (-30.0, -20.5)
HALL = (-20.5, 7.0)
STORE = (7.0, 24.0)
CORNER = (24.0, 38.0)
FORGE = (38.0, 54.0)
## Where a landmark has its foot: in the yard behind, at the end of the lane.
LANDMARK = (-25.4, -63.0)
## What only one of the grounds has stands here: something tall in the open
## corner, something long and something low behind the fence.
TALL_SITE = (30.4, -33.4)
## The workshops at both ends look at the pitch from here.
SIDE = 41.0
## The dock of the store: how high, how deep, and its ends.
DOCK, DOCK_DEEP, DOCK_X = 1.1, 2.6, (7.3, 18.0)
## The wall along the street on the near side, and the houses across it.
NEAR_FRONT = 33.0
## The part of the ground that one chart of light covers: x0, x1, z0, z1.
LIT = (-EAST, EAST, -46.0, NEAR)
## The part of the ground the map of its wear covers: x, z, width, depth.
WEAR = (-64.0, -50.0, 128.0, 80.0)
## Yard lamps: x and z. Their light hangs over the lane.
LAMPS = ((-27.6, -19.4), (-9.9, -19.4), (7.4, -19.4), (25.4, -19.4), (-29.4, 6.0), (29.4, 6.0), (-40.0, -27.6),
         (42.0, -27.6))
