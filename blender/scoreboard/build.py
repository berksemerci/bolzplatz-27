# SPDX-License-Identifier: GPL-2.0-or-later
"""The scoreboards of an empty lot.

    blender -b --factory-startup -P blender/scoreboard/build.py [-- pictures models]

Writes to godot/art/models/scoreboard/ what is written on them (pictures.py)
and scoreboard.glb with their parts (boards.py):

    Board1, Board2, Board3   a chalkboard, plates to flip, lamps
    Hold1_0 to Hold3_3       what holds each of them in front of nothing, behind
                             one tier, behind two, and at the parapet of a third

They are made with what the stands are made with, and of the same tiles.
"""

import os
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
sys.path.insert(0, os.path.join(ROOT, "blender", "stands"))
sys.path.insert(0, os.path.join(ROOT, "blender", "scoreboard"))
import boards  # noqa: E402
import kit  # noqa: E402
import pictures  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "scoreboard")


def lifted(by):
    m = np.eye(4)
    m[2, 3] = by
    return m


def models():
    parts = {}
    for step in (1, 2, 3):
        board = boards.BOARDS[step]()
        # High up there is no ground to keep the light off.
        kit.shade(board, reach=0.7)
        parts["Board%d" % step] = board
        for reached in range(4):
            held = boards.holder(step, reached)
            high = 0.0 if reached == 3 else boards.CHALK_HEIGHT if (step, reached) == (1, 0) \
                else boards.HEIGHTS[reached]
            kit.shade(held, [(board, lifted(high))], 1.0)
            if reached < 3:
                wide = boards.SIZES[step][0] / 2
                kit.shade_on_ground(held, kit.tree([(held, 0.0)]), -wide, wide, -0.5, 1.4,
                                    0.24, 0.8, 0.6)
            parts["Hold%d_%d" % (step, reached)] = held
    for name, shape in parts.items():
        kit.check(name, shape)
    kit.write(os.path.join(OUT, "scoreboard.glb"), parts)


def main():
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["pictures", "models"]
    if "pictures" in wanted:
        pictures.main(OUT)
    if "models" in wanted:
        models()


if __name__ == "__main__":
    main()
