# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the streets of terraced houses, the green between them and a mill.

    blender -b --factory-startup -P blender/terraces/build.py

writes into godot/art/models/terraces/. It uses the kit, the materials and
the bake of the harbour (blender/harbour/) and parts of the canal and the lot
(blender/canal/, blender/lot/).

Only a part, while working on it:

    blender -b --factory-startup -P blender/terraces/build.py -- wear
    blender -b --factory-startup -P blender/terraces/build.py -- mill
    blender -b --factory-startup -P blender/terraces/build.py -- models --samples 64
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for _place in ("lot", "canal", "harbour"):
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), _place))
sys.path.insert(0, HERE)

import gathered  # noqa: E402
import making  # noqa: E402
import mill  # noqa: E402
import worn  # noqa: E402


def main():
    o = making.options("terraces", ("wear", "mill", "models"))
    if o.what in ("all", "wear"):
        making.save_wear(o, worn.paint())
    if o.what in ("all", "mill"):
        # The mill and its sails, which the game puts up, with the lamps of
        # the street that are near. The sails are modelled around their hub.
        making.make_apart(o, gathered.mill_kits(), "mill", gathered.mill_lamps(), [0.0, mill.HUB[0]])
    if o.what in ("all", "models"):
        making.make_place(o, gathered, "terraces")


if __name__ == "__main__":
    main()
