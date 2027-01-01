# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything in the allotments is, in the axes of the game: x along the
pitch, y up, z towards the camera, in metres. Imported by the other scripts;
the few numbers the game needs too are repeated in gardens_models.gd."""
import numpy as np

## Half size of the cage with its fence, and how far the path around it goes.
CAGE_X, CAGE_Z = 23.14, 13.14
RING_X, RING_Z = 25.9, 15.7
GROUND = -0.03
## The part of the ground that one chart of light covers: x0, x1, z0, z1.
LIT = (-47.0, 47.0, -64.0, 30.0)
## The part of the ground the map of its wear covers: x, z, width, depth.
WEAR = (-48.0, -66.0, 96.0, 96.0)

## Eight plots lie side by side behind the far fence, from these x to the next,
## between their front fences and the hedge along the lane.
EDGES = (-40.0, -30.0, -20.0, -10.0, 0.0, 10.0, 20.0, 30.0, 40.0)
FRONT, BACK = -16.9, -32.5
LANE = (-35.8, -33.0)
## The yards of the terraces begin at their wall, the houses at HOMES.
WALL, HOMES = -36.6, -46.0
ROWS = ((-47.5, 8.5), (23.5, 47.5))
## Between the two rows is a place for carts and cars; the church is behind.
GAP = (9.5, 22.5)
CHURCH = (14.0, -88.0)
## Behind the camera: a lane, the plots beyond it and the houses there.
NEAR_LANE, NEAR_HOMES = (27.0, 29.8), 58.0
END_HOMES = 74.0
## At the right end lies the place where the gardeners leave their cars.
PARKING = (29.6, 43.5, -8.6, 7.6)

## Gates in the front fences: their middle. Paths lead from them to the sheds.
GATES = (-34.1, -22.7, -15.0, -8.4, 5.0, 15.0, 27.5, 35.1)
SHEDS = ((-34.4, -28.4), (-22.9, -28.6), (-15.0, -28.3), (-8.0, -28.6), (3.0, -28.2), (15.0, -29.4), (27.3, -28.8),
         (35.3, -28.4))

## Paths: x0, x1, z0, z1 and what they are made of.
WAYS = (
    (-RING_X, RING_X, -RING_Z, RING_Z, "gravel"),
    (-120.0, 120.0, *LANE, "gravel"), (-120.0, 120.0, *NEAR_LANE, "gravel"),
    (GAP[0], GAP[1], -46.5, LANE[0] + 0.1, "gravel"), (*PARKING, "gravel"),
        (RING_X - 0.1, PARKING[0] + 0.1, -1.6, 1.6, "gravel"),
    (12.9, 14.5, -64.0, -46.4, "gravel"),
    (35.0, 37.4, PARKING[3] - 0.1, NEAR_LANE[0] + 0.1, "gravel"),
    (-34.7, -33.5, -28.4, FRONT, "cinders"), (-23.3, -22.1, -28.6, FRONT, "cinders"),
        (-15.6, -14.4, -26.9, FRONT, "slabs"),
    (-9.0, -7.8, -28.6, FRONT, "cinders"), (4.5, 5.5, -26.6, FRONT, "slabs"), (14.3, 15.7, -29.4, FRONT, "slabs"),
    (26.9, 28.1, -28.8, FRONT, "cinders"), (34.5, 35.7, -28.4, FRONT, "cinders"),
    (6.1, 9.0, -25.0, -22.0, "slabs"), (-36.6, -35.4, -15.0, NEAR_LANE[0] + 0.1, "cinders"),
    (-35.5, -RING_X + 0.1, 3.4, 4.6, "cinders"), (-0.9, 0.9, RING_Z - 0.1, NEAR_LANE[0] + 0.1, "slabs"),
    (-22.0, 22.0, 21.0, 21.9, "cinders"))

## Beds: x0, x1, z0, z1, what grows in their rows from the back to the front
## (see crops.py), and whether boards hold them.
BEDS = (
    # The bee-keeper.
    (-39.3, -35.3, -21.4, -17.9, ("Potato",) * 4, False), (-32.9, -30.7, -21.4, -17.9, ("Strawberry",) * 5, True),
    # Pumpkins and maize.
    (-29.3, -23.9, -22.4, -17.9, ("Pumpkin",) * 3, False), (-29.3, -25.9, -30.0, -24.4, ("Maize",) * 7, False),
    (-21.6, -20.7, -27.0, -17.9, ("Cabbage",) * 14, True),
    # Flowers.
    (-19.3, -16.1, -20.3, -17.9, ("Dahlia",) * 3, False), (-13.9, -10.7, -20.3, -17.9, ("Phlox",) * 3, False),
    (-19.3, -16.1, -24.0, -21.3, ("Phlox",) * 3, False), (-13.9, -10.7, -24.0, -21.3, ("Dahlia",) * 3, False),
    (-19.5, -17.8, -31.6, -26.4, ("Sunflower",) * 6, False), (-12.2, -10.5, -31.6, -26.4, ("Sunflower",) * 6, False),
    # Vegetables in rows one could measure.
    (-7.1, -0.7, -19.6, -17.9, ("Lettuce",) * 4, False), (-7.1, -0.7, -22.2, -20.3, ("Cabbage",) * 3, False),
    (-7.1, -0.7, -24.3, -22.9, ("Leek",) * 4, False), (-7.1, -0.7, -26.3, -25.0, ("Carrot",) * 4, False),
    (-4.9, -0.7, -30.8, -27.9, ("Bean",) * 4, False), (-9.7, -9.2, -27.4, -17.9, ("Strawberry",) * 12, False),
    # The family.
    (0.6, 3.9, -18.9, -17.8, ("Phlox", "Lettuce"), False), (8.3, 9.5, -21.3, -17.9, ("Strawberry",) * 6, True),
    (6.3, 7.9, -18.9, -17.8, ("Dahlia",), False), (8.3, 9.5, -31.4, -26.4, ("Sunflower",) * 3 + ("Phlox",) * 3, True),
    # Under glass.
    (10.8, 13.7, -19.5, -17.9, ("Carrot",) * 5, True), (16.3, 19.3, -19.5, -17.9, ("Lettuce",) * 4, True),
    (10.8, 13.7, -21.8, -20.2, ("Leek",) * 6, True), (16.3, 19.3, -21.8, -20.2, ("Cabbage",) * 3, True),
    # Hens.
    (20.8, 26.3, -20.4, -17.9, ("Potato",) * 3, False), (28.7, 29.5, -27.4, -17.9, ("Rhubarb",) * 11, False),
    # The last plot.
    (30.8, 34.0, -20.8, -17.9, ("Cabbage",) * 5, False), (36.3, 39.3, -20.8, -17.9, ("Potato",) * 4, False),
    (30.8, 33.2, -27.0, -23.0, ("Bean",) * 5, False), (37.2, 39.3, -27.0, -22.4, ("Pumpkin",) * 3, False),
    # Beyond the ends.
    (-34.4, -28.2, -13.6, -11.2, ("Potato",) * 3, False), (-34.4, -28.2, -9.8, -7.6, ("Cabbage",) * 4, False),
    (-34.4, -28.2, -6.2, -4.2, ("Leek",) * 6, False), (-34.4, -28.2, -2.8, -0.6, ("Phlox",) * 3, False),
    (-34.4, -28.2, 6.0, 8.4, ("Potato",) * 3, False), (-34.4, -28.2, 9.8, 12.0, ("Lettuce",) * 4, False),
    (-44.6, -41.2, -13.0, -7.0, ("Maize",) * 7, False), (-44.6, -41.2, 5.6, 11.0, ("Pumpkin",) * 3, False),
    (28.6, 34.2, -14.0, -11.4, ("Carrot",) * 5, False), (36.0, 43.0, -14.0, -11.0, ("Potato",) * 4, False),
    (28.6, 33.6, 10.0, 13.0, ("Cabbage",) * 5, False), (39.0, 43.6, 10.0, 14.6, ("Pumpkin",) * 3, False),
    # In front of the camera's feet, all of it low.
    (-21.6, -12.6, 17.3, 18.9, ("Strawberry",) * 3, True), (-10.8, -2.2, 17.3, 18.9, ("Lettuce",) * 3, True),
    (2.2, 10.8, 17.3, 18.9, ("Carrot",) * 3, True), (12.6, 21.6, 17.3, 18.9, ("Cabbage",) * 3, True),
    (-21.6, -12.6, 23.0, 25.6, ("Potato",) * 3, False), (-10.8, -2.2, 23.0, 25.6, ("Rhubarb",) * 3, False),
    (2.2, 10.8, 23.0, 25.6, ("Pumpkin",) * 2, False), (12.6, 21.6, 23.0, 25.6, ("Potato",) * 3, False))
## Bare ground the hens have scratched up, and the yard of the compost.
BARE = ((20.9, 26.4, -27.3, -21.3), (21.0, 26.0, -32.0, -29.8))

## Where light comes from at night: lanterns on posts.
LANTERNS = ((-26.6, -16.4), (-10.0, -16.35), (10.0, -16.35), (26.6, -16.4), (-27.0, -36.2), (-4.0, -36.2),
            (11.0, -36.1),
            (30.0, -36.2), (29.2, -9.2), (29.2, 8.4), (-27.0, 2.6), (-11.6, 29.95), (11.6, 29.95))


def boxed(box, x, z, more=0.0):
    """True for points within x0, x1, z0, z1."""
    return (x > box[0] - more) & (x < box[1] + more) & (z > box[2] - more) & (z < box[3] + more)


def beyond(box, x, z):
    """How far points are from a box: less than nothing within."""
    return np.maximum(np.maximum(box[0] - x, x - box[1]), np.maximum(box[2] - z, z - box[3]))


def on_way(x, z, more=0.0):
    found = np.zeros(np.shape(x), dtype=bool)
    for way in WAYS:
        found |= boxed(way, x, z, more)
    return found


def in_bed(x, z, more=0.0):
    found = np.zeros(np.shape(x), dtype=bool)
    for bed in (*BEDS, *BARE):
        found |= boxed(bed, x, z, more)
    return found
