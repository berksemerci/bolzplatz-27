# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the tram depot: its halls, its tracks and the cars on them.

    blender -b --factory-startup -P blender/depot/build.py

writes into godot/art/models/depot/. It uses the kit, the materials and the
bake of the harbour (blender/harbour/) and parts of the canal, the terraces
and the lot (blender/canal/, blender/terraces/, blender/lot/).

Only a part, while working on it:

    blender -b --factory-startup -P blender/depot/build.py -- wear
    blender -b --factory-startup -P blender/depot/build.py -- models --samples 64
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for _place in ("lot", "terraces", "canal", "harbour"):
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), _place))
sys.path.insert(0, HERE)

import depot_all  # noqa: E402
import depot_dusk  # noqa: E402
import depot_worn  # noqa: E402
import making  # noqa: E402


def main():
    o = making.options("depot", ("wear", "models"))
    if o.what in ("all", "wear"):
        making.save_wear(o, depot_worn.paint())
    if o.what in ("all", "models"):
        with depot_dusk.more_light(depot_all.more_light()):
            making.make_place(o, depot_all, "depot")


if __name__ == "__main__":
    main()
