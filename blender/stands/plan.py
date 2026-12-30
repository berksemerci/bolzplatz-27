# SPDX-License-Identifier: GPL-2.0-or-later
"""The measures of everything that is built for those who watch, in metres.

The first part repeats godot/data/seating.gd, which decides them:
godot/tests/test_stands.gd holds what is built here against it. x runs along a
side of the pitch, y away from the pitch, z up, all from the edge of the cage.
"""

BLOCK_WIDTH = 13.2
AISLE = 1.2
SEAT_WIDTH = 0.6
ROW_SEATS = 20
## For every tier its rows: how far back the seats are, how high their floor.
ROWS = [[(1.9, 0.35), (2.75, 0.75)],
        [(3.6, 1.2), (4.45, 1.65)],
        [(4.3, 4.0), (5.15, 4.5), (6.0, 5.0)]]
ROW_DEPTH = 0.85
SEAT_HEIGHT = 0.44
STAND_DEPTH = 6.6
ROOF = 7.6
BENCH_WIDTH = 3.6
BENCH_SEATS = 6
## Half its width, its depth, its height.
KIOSK_SIZE = (2.4, 2.9, 2.8)
ADVERT_SIZE = (6.0, 0.9)

## The arms of a corner: how long they are and how many seats a row has there,
## along a touchline and behind a goal. What is left of an arm is its aisle.
ARMS = {"Long": (10.0, 14), "Short": (6.6, 9)}
## The way in, from the corner of the cage, and the seats of the rows beside it.
TUNNEL_WIDTH = 2.8
TUNNEL_SEATS = 12
## The seats of every row in the wedge, half of them on each side of an angle.
WEDGE = [[4, 6], [8, 10], [10, 12, 14]]

# --- what only the models know ---------------------------------------------------

HALF = BLOCK_WIDTH / 2
## A row begins this far in front of the middle of its seats: behind the
## backs of the row before it.
BEFORE_SEAT = 0.53
## Frames that carry a block, along it.
FRAME = 2.2
## The upper tier: the front of its deck, its underside there, the top of its
## parapet, the columns behind the lower rows and those at the back.
DECK_FRONT = 3.7
DECK_UNDER = 3.68
PARAPET = 4.68
COLUMN = 5.02
BACK = 6.5
COLUMNS = 4.4
## The roof: front edge and back edge as (back, height).
ROOF_FRONT = (3.3, 7.86)
ROOF_BACK = (6.95, 7.42)
## The top of the masts that hold the roof.
MAST = 9.1
## How far the shade under a stand is drawn past its ends.
SHADE = 1.5


def edge(row):
    """Where the floor of a row begins."""
    return row[0] - BEFORE_SEAT


def seat_places():
    """The middles of the seats of a row, along it."""
    half = ROW_SEATS // 2
    return [(i - (ROW_SEATS - 1) * 0.5) * SEAT_WIDTH + (AISLE / 2 if i >= half else -AISLE / 2)
            for i in range(ROW_SEATS)]


def frames():
    """Where the frames of a block stand. The one at its right end belongs to
    the next block or to the end of the stand."""
    return [-HALF + FRAME * i for i in range(6)]


def columns():
    return [-HALF + COLUMNS * i for i in range(3)]
