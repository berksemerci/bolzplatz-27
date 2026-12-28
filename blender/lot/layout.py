# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything around the empty lot is, in the axes of the game: x along
the pitch, y up, z towards the camera, in metres. Imported by the other
scripts; the few numbers the game needs too are repeated in lot_models.gd."""

## Half size of the earth the pitch is played on, with its soft edge.
PITCH_X, PITCH_Z = 23.0, 13.0
## The ground lies this much under the pitch.
GROUND = -0.03
## The ring that later stages build on ends here. Whatever lies inside it is
## loose junk and a mesh of its own.
RING_X, RING_FAR, RING_NEAR = 34.0, -24.0, 19.0
## The part of the ground its map covers: x, z, width, depth.
MAP = (-64.0, -44.0, 128.0, 68.0)
## How far there is anything.
REACH = 210.0

## The fences at the end of the gardens, and the backs of the houses.
FENCE, HOUSES = -25.6, -40.0
## The gardens from left to right: where each begins and ends. The old tree
## stands in the gap between the third and the fourth, where the fence has
## moved back.
GARDENS = [(-29.6, -21.8), (-21.8, -14.0), (-14.0, -6.4), (4.4, 12.4), (12.4, 20.6)]
NOOK = (-6.4, 4.4, -29.4)
OLD_TREE = (-1.4, -28.9)
## The lane between the garages and the gardens.
LANE = (-35.6, -30.0)
## The garages: where their row begins, how many, how wide, their front.
GARAGES = (-54.4, 6, 3.05, -28.0)
## The house whose neighbour is gone.
GABLE = (22.4, 35.4, -30.0)
## The street that leads away on the right, and the one behind the camera.
STREET = (39.0, 46.0)
NEAR_STREET = (24.6, 31.4)

## Beds in the gardens: x, z, half their size.
BEDS = [(-27.2, -29.0, 1.3, 2.1), (-24.0, -30.0, 1.0, 2.6), (-16.2, -29.6, 1.2, 2.4),
        (-11.6, -28.2, 1.9, 0.9), (-11.6, -31.0, 1.9, 0.9), (6.6, -29.8, 1.2, 2.6),
        (9.8, -31.0, 1.0, 1.8), (18.6, -29.0, 1.1, 2.0)]

## Ways people have trodden: points, and how wide.
PATHS = [([(-33.0, -44.0), (-32.8, -28.0), (-30.5, -22.5), (-25.5, -16.4), (-18.0, -9.0)], 1.0),
         ([(18.0, 8.0), (25.5, 14.6), (31.5, 18.4), (38.0, 23.0), (41.0, 25.0)], 1.1),
         ([(-1.2, -26.0), (0.6, -21.0), (4.0, -15.0), (6.0, -11.0)], 0.7),
         ([(20.0, -11.5), (26.5, -17.0), (33.0, -21.6), (39.5, -24.0)], 0.8),
         ([(-23.0, 4.0), (-29.0, 6.0), (-37.0, 6.5), (-44.0, 5.0)], 0.6),
         ([(8.4, -24.9), (5.2, -22.0), (3.0, -17.0)], 0.4)]
## Where cars have driven to the garages: the middle between their wheels.
TRACK = [(48.0, -8.0), (42.0, -12.5), (34.0, -17.3), (24.0, -19.9), (10.0, -20.9), (-6.0, -20.4),
         (-20.0, -19.8), (-31.0, -21.4), (-40.0, -23.0), (-54.0, -24.4)]
WHEELS = 0.74
## Water left by the rain: x, z, half its length and width, a turn in degrees.
PUDDLES = [(-9.0, -19.6, 1.9, 0.42, 2), (-14.4, -20.7, 1.3, 0.36, -3), (17.0, -19.8, 2.3, 0.5, -6),
           (29.6, -18.2, 1.5, 0.6, -20), (-35.0, -23.2, 2.0, 0.9, 10), (-28.6, -2.0, 1.4, 2.0, 0),
           (28.4, 5.4, 1.2, 1.7, 0), (-45.0, -24.0, 1.8, 0.5, 5), (10.0, 17.6, 2.0, 0.6, 4),
           (-20.0, 18.0, 1.4, 0.5, -6)]

## The lamp over the garages.
GARAGE_LAMP = (-45.25, 2.25, -27.43)
## Where lamps stand and which way they lean, in degrees: x, z, turn.
LAMPS = [(-35.0, -25.6, 25), (37.2, -25.2, -38), (-38.0, 21.0, 130), (37.2, 21.0, -130),
         (37.8, -62.0, 90), (47.2, -92.0, -90)]


def lamps():
    """Where light comes from at night: a place and how strong."""
    import math
    out = []
    for i, (x, z, turn) in enumerate(LAMPS):
        a = math.radians(turn)
        out.append(((x + math.sin(a) * 1.1, 4.5, z + math.cos(a) * 1.1), 2.6 if i < 4 else 1.4))
    out.append((GARAGE_LAMP, 0.9))
    return out


