# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything at the tram depot is, in the axes of the game: x along the
pitch, y up, z towards the camera, in metres. Imported by the other scripts;
the few numbers the game needs too are repeated in depot_models.gd."""
import math

## Half size of the cage with its fence.
CAGE_X, CAGE_Z = 23.14, 13.14
## The yard the cage stands in: half its length and its near edge.
EAST, NEAR = 31.14, 19.14
STREET, PAVEMENT = 7.0, 2.5
## The paving lies this much under the pitch, the streets a little deeper.
GROUND, ROAD = -0.03, -0.1
## The platform of the stop: x0, x1, z0, z1, and how high it is.
PLATFORM = (-21.6, -5.6, -17.05, -15.0)
STEP = 0.16
## Half the gauge of the tracks, and half the width of a car on them.
GAUGE, CAR = 0.55, 1.09
## The two tracks that run along the lane, and the wire over them.
NEAR_TRACK, FAR_TRACK = -18.5, -22.0
WIRE = 5.35
## The fronts of the halls, and how far the last of them reaches back.
FRONT, BACK = -33.6, -62.0
## The car shed: four gables of this width, with two gates each.
SHED, BAY, BAYS = -22.0, 11.0, 4
GATE, SPRING, RISE, APART = 1.95, 3.75, 0.75, 2.62
EAVE, PEAK = 5.15, 8.3
## What the gates show: open and lit, open with a car inside, or closed.
GATES = ["closed", "open", "closed", "open", "car", "closed", "open", "closed"]
## The workshop on the left with its saw-tooth roof, and the offices.
WORKSHOP = (-46.0, -26.2)
OFFICE = (27.4, 45.0)
## The turntable before the workshop: x, z, radius.
TABLE = (-36.1, -27.7, 4.5)
## The siding with its buffer stop on the right.
SIDING = -26.3
## The part of the ground that one chart of light covers: x0, x1, z0, z1.
LIT = (-46.0, 46.0, FRONT - 0.5, NEAR)
SIDE_FRONT = EAST + STREET + PAVEMENT
NEAR_FRONT = NEAR + STREET + PAVEMENT
## The part of the ground the map of its wear covers: x, z, width, depth.
WEAR = (-64.0, -52.0, 128.0, 80.0)


def gates():
    """The middle of every gate of the car shed along x."""
    return [SHED + BAY * (i + 0.5) + s * APART for i in range(BAYS) for s in (-1, 1)]


def arc(x, z, radius, turn0, turn1, steps=14):
    """Points on a circle around x, z; a turn of 0 is towards positive x, one
    of 90 degrees towards negative z."""
    return [(x + radius * math.cos(math.radians(turn0 + (turn1 - turn0) * i / steps)),
             z - radius * math.sin(math.radians(turn0 + (turn1 - turn0) * i / steps))) for i in range(steps + 1)]


def fan():
    """The tracks that leave the lane for the gates, from the lane inwards."""
    radius = abs(FRONT - FAR_TRACK) - 1.2
    out = []
    for i, x in enumerate(gates()):
        s = 1 if i < 5 else -1
        bend = arc(x - s * radius, FAR_TRACK - radius, radius, -90 if s > 0 else 270, 0 if s > 0 else 180)
        out.append(bend + [(x, FRONT - 15.0)])
    return out


def tracks():
    """The middle line of every track."""
    x, z, radius = TABLE
    # A bend of 40 degrees that looks at the middle of the turntable.
    bend = arc(x + radius * math.cos(math.radians(40)) + 12.0 * math.sin(math.radians(40)), FAR_TRACK - 12.0, 12.0,
               -90, -130, 10)
    cross = [(7.0 + 12.0 * t, NEAR_TRACK + (FAR_TRACK - NEAR_TRACK) * (3 * t * t - 2 * t * t * t))
             for t in [i / 14 for i in range(15)]]
    return [[(-62.0, NEAR_TRACK), (62.0, NEAR_TRACK)], [(-62.0, FAR_TRACK), (62.0, FAR_TRACK)],
            *fan(), bend, [(x, z - radius), (x, FRONT - 9.0)], cross,
            [(25.2, SIDING), (62.0, SIDING)]]
