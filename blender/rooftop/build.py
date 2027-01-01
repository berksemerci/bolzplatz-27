# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the roof of a tower with the cage on it, and the city around it.

    blender -b --factory-startup -P blender/rooftop/build.py

writes into godot/art/models/rooftop/. It uses the kit, the materials and the
bake of the harbour (blender/harbour/) and parts of the canal, the lot, the
terraces and the market.

Only a part, while working on it:

    blender -b --factory-startup -P blender/rooftop/build.py -- wear
    blender -b --factory-startup -P blender/rooftop/build.py -- extras
    blender -b --factory-startup -P blender/rooftop/build.py -- models --samples 64
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for folder in ("market", "lot", "terraces", "canal", "harbour"):
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), folder))
sys.path.insert(0, HERE)

import making  # noqa: E402
import rooftop_gathered  # noqa: E402
import rooftop_worn  # noqa: E402


def main():
    o = making.options("rooftop", ("wear", "extras", "models"))
    if o.what in ("all", "wear"):
        making.save_wear(o, rooftop_worn.paint())
    if o.what in ("all", "extras"):
        # What the game puts up where a ground wants it: the house a landmark
        # stands on, which hangs over the ground it is baked on, and a tub.
        making.make_apart(o, rooftop_gathered.extras(), "extras", heights=[30.0, 0.0])
    if o.what in ("all", "models"):
        making.make_place(o, rooftop_gathered, "rooftop")


if __name__ == "__main__":
    main()
