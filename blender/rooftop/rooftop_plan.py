# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything on the roof and in the city around it is, in the axes of
the game: x along the pitch, y up, z towards the camera, in metres. Imported
by the other scripts of this place; the few numbers the game needs too are
repeated in rooftop_models.gd."""

## Half size of the cage with its fence.
CAGE_X, CAGE_Z = 23.14, 13.14
## The roof: half its length, its far and its near edge.
ROOF_X, ROOF_FAR, ROOF_NEAR = 31.14, -21.14, 19.14
## Felt, pebbles and slabs, a little above what the game lays under the cage.
FELT, PEBBLES, SLABS = 0.0, 0.025, 0.045
## The upstand around the roof and the rail on it.
UPSTAND, RAIL, THICK = 0.42, 1.1, 0.3
## The walk of slabs around the cage.
WALK = 1.5
## The streets, and the land, which the game lays a little lower.
STREET = -41.6
PAVEMENT = STREET + 0.16

## The streets around the block: x or z from and to.
FAR_STREET, NEAR_STREET = (-37.0, ROOF_FAR), (ROOF_NEAR, 35.0)
SIDE_STREET = (ROOF_X, 47.0)
## The boulevard that leads away from the far street, and where it is crossed.
BOULEVARD = (5.0, 21.0)
CROSSING = (-104.0, -90.0)
## The river with its bridge: the deck follows the boulevard.
RIVER = (-300.0, -236.0)
BRIDGE_X, DECK = 13.0, -29.0
PYLONS = (-250.0, -286.0)
## Where the hill begins behind the river, and the ring of hills around it all.
HILL, RING = -306.0, 545.0
## The tower of the television, far away on the hill.
MAST = (66.0, -402.0)

## The roof another landmark or a garden stands on: its middle and half size.
## Its height follows what stands there; the game puts it up.
PLINTH, PLINTH_HALF = (-15.0, -78.0), 9.2

## The hut over the lift and the stairs: the middle of its front, its half
## width, depth and height; then the corner of boards the people made.
HUT = (18.6, -16.9)
HUT_HALF, HUT_DEEP, HUT_HIGH = 2.3, 3.5, 2.85
DECK_X, DECK_Z = (-20.4, -8.3), (-20.4, -15.9)
TANK = (27.4, -17.4)
LOFT = (-27.9, -9.0)

## Neighbours whose roofs one looks at: x0, x1, z far, z front, height.
ATELIER = (-31.0, -18.2, -57.0, -37.0, -2.2)
GARDEN = (-18.2, -5.0, -57.0, -37.0, -3.5)
MANSION = (-5.0, 5.0, -54.0, -37.0, -1.9)
HOTEL = (21.0, 31.0, -56.0, -37.0, 4.6)
## Tubs with small trees in the garden and on the hotel: x, z.
GARDEN_TREES = [(-17.3, -47.0), (-5.9, -38.1), (-11.3, -55.8), (-5.9, -49.4), (-11.1, -37.9)]
HOTEL_TREES = [(21.9, -37.9), (30.1, -37.9), (21.9, -46.0), (25.7, -37.9)]

## Lamps on posts on this roof.
POSTS = [(-24.6, -15.0), (-6.4, -15.0), (6.4, -15.0), (24.6, -15.0), (-26.4, 13.6), (26.4, 13.6), (-27.0, 3.0),
         (27.0, -1.5)]

## The part of the ground the map of its wear covers: x, z, width, depth; all
## of it is the first chart of the light map.
WEAR = (-32.0, -22.0, 64.0, 42.0)
