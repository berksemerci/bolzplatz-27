# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes everything the banks of the canal are built of.

    blender -b --factory-startup -P blender/canal/build.py

writes into godot/art/models/canal/. It uses the kit, the materials and the
bake of the harbour (blender/harbour/).

Only a part, while working on it:

    blender -b --factory-startup -P blender/canal/build.py -- wear
    blender -b --factory-startup -P blender/canal/build.py -- models --samples 64
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "harbour"))
sys.path.insert(0, HERE)

import making  # noqa: E402
import spots as p  # noqa: E402
import together  # noqa: E402
import traces  # noqa: E402


def main():
    o = making.options("canal", ("wear", "models"))
    if o.what in ("all", "wear"):
        making.save_wear(o, traces.paint())
    if o.what in ("all", "models"):
        things = making.make_place(o, together, "canal")
        making.shore_map(o, things, ("Boats",), p.BASIN, p.WATER, (p.FAR_EDGE, p.EDGE), 128)


if __name__ == "__main__":
    main()
