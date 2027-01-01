# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the streets between the blocks of flats: shops, balconies, a kiosk, a
square with a fountain.

    blender -b --factory-startup -P blender/flats/build.py

writes into godot/art/models/flats/. It uses the kit, the materials and the
bake of the harbour (blender/harbour/) and parts of the canal, the terraces
and the lot (blender/canal/, blender/terraces/, blender/lot/).

Only a part, while working on it:

    blender -b --factory-startup -P blender/flats/build.py -- wear
    blender -b --factory-startup -P blender/flats/build.py -- extras
    blender -b --factory-startup -P blender/flats/build.py -- models --samples 64
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for _place in ("lot", "terraces", "canal", "harbour"):
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), _place))
sys.path.insert(0, HERE)

import flat_gathered  # noqa: E402
import flat_worn  # noqa: E402
import making  # noqa: E402


def main():
    o = making.options("flats", ("wear", "extras", "models"))
    if o.what in ("all", "wear"):
        making.save_wear(o, flat_worn.paint())
    if o.what in ("all", "extras"):
        # Under a lamp of the street at night.
        making.make_apart(o, flat_gathered.apart(), "extras", [((3.0, 4.6, 2.5), 0.72)])
    if o.what in ("all", "models"):
        making.make_place(o, flat_gathered, "flats")


if __name__ == "__main__":
    main()
