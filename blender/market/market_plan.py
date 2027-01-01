# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything on the old market square is, in the axes of the game: x
along the pitch, y up, z towards the camera, in metres. Imported by the other
scripts; the few numbers the game needs too are repeated in
market_models.gd."""

## Half size of the cage with its fence.
CAGE_X, CAGE_Z = 23.14, 13.14
## The paving lies this much under the pitch, the walk along the houses above.
GROUND, WALK = -0.03, 0.07
## The fronts of the houses around the square.
FAR_FRONT, SIDE_FRONT, NEAR_FRONT = -31.0, 38.0, 31.0
## How wide the walk in front of them is, and how deep the arcades are.
PAVEMENT, ARCADE = 1.9, 1.95
DEEP = 10.0
## The far row, from left to right: where each part begins. A lane, two houses,
## the plot of the tower, the town hall, the café, a house, another lane.
LANE_W = (-27.9, -24.0)
PLOT = (-12.0, -2.4)
HALL = (-2.4, 12.8)
CAFE = (12.8, 20.8)
LANE_E = (27.0, 30.8)
OUTER = 62.0
## The middle of the plot, where the game puts a tower or an old tree.
TOWER = (-7.2, -36.2)
## The rows at both ends reach from z to z; streets lead away past them.
SIDE_Z = (-24.6, 24.6)
## The town behind the far row, and behind the others.
SECOND, THIRD = -51.0, -74.0
SECOND_SIDE, SECOND_NEAR = 66.0, 58.0
## The fountain and how wide its step is.
FOUNTAIN, FOUNTAIN_R = (5.4, -24.3), 3.9
## The stalls behind the cage: x, z, turn, what each sells, who paints its
## stripes and with what. The first row, the second, and some at the ends.
CREAM = (0.93, 0.9, 0.81)
OCHRE, SAGE, RUST, BLUE = ((1, 1, 1), "accent"), ((0.5, 0.59, 0.45), "own"), ((0.69, 0.4, 0.3), "own"), \
    ((0.45, 0.55, 0.63), "own")
## Canvas without stripes.
LINEN = ((0.9, 0.85, 0.74), "plain")
STALLS = [(-23.4, -18.6, 2, "cloth", BLUE), (-19.3, -18.5, -1, "greens", SAGE), (-15.2, -18.6, 1, "fruit", OCHRE),
          (-11.0, -18.5, -2, "cheese", RUST), (-6.9, -18.6, 1, "bread", OCHRE),
          (11.9, -18.5, -2, "fish", BLUE), (18.7, -18.6, 1, "pottery", OCHRE), (22.9, -18.5, -1, "baskets", SAGE)]
STALLS_2 = [(-21.9, -25.2, -1, "fruit", RUST), (-17.6, -25.1, 2, "spices", LINEN), (-13.4, -25.2, -1, "honey", SAGE),
            (23.4, -25.3, 1, "greens", RUST)]
STALLS_3 = [(-31.6, -9.0, 90, "pottery", OCHRE), (-31.5, -4.6, 91, "greens", SAGE),
            (31.6, -2.0, -90, "fruit", RUST), (31.5, 2.5, -89, "cloth", LINEN)]
## The flower stand, the handcarts, the tricycle: x, z, turn.
FLOWERS = (-2.3, -18.3, 0)
CART, BARROW, TRICYCLE = (15.3, -17.3, 168), (-25.6, -22.0, 20), (1.1, -19.6, 158)
## Lanterns on posts: x, z.
LANTERNS = [(-9.0, -22.2), (-0.6, -22.0), (11.4, -22.0), (20.9, -22.1), (-26.2, -15.6), (26.2, -15.6),
            (-26.2, 15.6), (26.2, 15.6), (-31.0, 24.5), (31.0, 24.5), (-10.0, 27.9), (10.0, 27.9)]
## The part of the ground that one chart of light covers: x0, x1, z0, z1.
LIT = (-38.0, 38.0, -34.4, 31.0)
## The part of the ground the map of its wear covers: x, z, width, depth.
WEAR = (-56.0, -47.0, 112.0, 84.0)
