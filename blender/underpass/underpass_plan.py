# SPDX-License-Identifier: GPL-2.0-or-later
"""Where everything at the underpass is, in the axes of the game: x along the
pitch, y up, z towards the camera, in metres. Imported by the other scripts;
the few numbers the game needs too are repeated in underpass_models.gd."""
import math

## Half size of the cage with its fence.
CAGE_X, CAGE_Z = 23.14, 13.14
## The ground lies this much under the pitch, and water this much.
GROUND, WATER = -0.03, -0.04
## The streets at both ends and behind the camera.
EAST, NEAR, STREET = 31.14, 19.14, 7.0
ROAD = -0.1
SIDE_FRONT, NEAR_FRONT = 40.84, 28.64

## The bridge: the edges of its deck, its two rows of piers, how high the
## beams hang, how high they are, and the top of the road.
FRONT, BACK = -18.75, -32.75
ROWS = (-20.3, -31.2)
SPAN = 12.0
LOW, BEAM, TOP = 6.5, 1.12, 7.95
PARAPET, BARRIER = 8.8, 11.5
## The places of the long beams.
BEAMS = (-19.75, -22.75, -25.75, -28.75, -31.75)
## Piers that are seen from near, and how far the bridge goes on.
PIERS = [(i + 0.5) * SPAN for i in range(-6, 6)]
REACH = 330.0
## Half the size of a pier and how much its corners are cut off.
PIER = (0.95, 0.72)
CUT = 0.22

## What closes the space under the bridge at its back, span by span.
WALL = -33.4
## The bank of the railway: its foot, its edge, its far edge, its height.
BANK = (-41.0, -45.4, -53.4, 1.9)
TRACKS = (-47.4, -51.2)
FLATS = -66.0

## Puddles under the deck that show what stands behind them: x, z, half their
## length and width.
PUDDLES = [(-9.4, -22.0, 2.7, 1.5), (0.9, -20.4, 2.5, 1.0), (12.4, -23.6, 3.0, 1.7), (-24.6, -21.8, 2.3, 1.2),
           (23.6, -25.4, 1.9, 1.3), (-15.6, -19.9, 1.4, 0.7), (16.0, -20.0, 1.3, 0.7), (-34.0, -25.0, 1.6, 1.5)]
## What the map of wear covers: x, z, width, depth.
WEAR = (-64.0, -48.0, 128.0, 80.0)
## The ground whose light is on the first chart: x0, x1, z0, z1.
LIT = (-50.0, 50.0, -41.0, 19.14)


def shore(puddle, count=26):
    """The outline of a puddle, counter-clockwise seen from above."""
    x, z, a, c = puddle
    out = []
    for i in range(count):
        t = 2 * math.pi * i / count
        r = 1.0 + 0.16 * math.sin(2 * t + x) + 0.1 * math.sin(3 * t + z * 1.7) + 0.06 * math.sin(5 * t + x * 2.1)
        out.append((x + math.cos(t) * a * r, z - math.sin(t) * c * r))
    return out
