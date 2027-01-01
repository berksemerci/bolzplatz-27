# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the works yard: workshops of brick around the cage, and what only a
gasworks or a brickyard has.

    blender -b --factory-startup -P blender/yard/build.py

writes into godot/art/models/yard/. It uses the kit, the materials and the
bake of the harbour (blender/harbour/) and parts of the canal, the lot and the
landmarks (blender/canal/, blender/lot/, blender/landmarks/).

Only a part, while working on it:

    blender -b --factory-startup -P blender/yard/build.py -- wear
    blender -b --factory-startup -P blender/yard/build.py -- extras
    blender -b --factory-startup -P blender/yard/build.py -- models --samples 64
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for _place in ("lot", "canal", "landmarks", "harbour"):
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), _place))
sys.path.insert(0, HERE)

import making  # noqa: E402
import tall_kit  # noqa: E402
import works_together  # noqa: E402
import works_wear  # noqa: E402


def main():
    o = making.options("yard", ("wear", "extras", "models"))
    if o.what in ("all", "wear"):
        making.save_wear(o, works_wear.paint())
    if o.what in ("all", "extras"):
        tall_kit.make_groups(o, works_together.groups(), "extras")
    if o.what in ("all", "models"):
        making.make_place(o, works_together, "yard")


if __name__ == "__main__":
    main()
