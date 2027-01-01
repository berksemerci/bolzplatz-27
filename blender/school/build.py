# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the school with its yard: classrooms behind ribbons of glass, a gym,
climbing frames, games on the ground, a garden.

    blender -b --factory-startup -P blender/school/build.py

writes into godot/art/models/school/. It uses the kit, the materials and the
bake of the harbour (blender/harbour/) and parts of the canal, the terraces,
the lot and the flats (blender/canal/, blender/terraces/, blender/lot/,
blender/flats/).

Only a part, while working on it:

    blender -b --factory-startup -P blender/school/build.py -- wear
    blender -b --factory-startup -P blender/school/build.py -- extras
    blender -b --factory-startup -P blender/school/build.py -- models --samples 64
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for _place in ("flats", "lot", "terraces", "canal", "harbour"):
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), _place))
sys.path.insert(0, HERE)

import making  # noqa: E402
import school_gathered  # noqa: E402
import school_worn  # noqa: E402


def main():
    o = making.options("school", ("wear", "extras", "models"))
    if o.what in ("all", "wear"):
        making.save_wear(o, school_worn.paint())
    if o.what in ("all", "extras"):
        # Under a lamp of the yard at night.
        making.make_apart(o, school_gathered.apart(), "extras", [((3.0, 4.6, 2.5), 0.72)])
    if o.what in ("all", "models"):
        making.make_place(o, school_gathered, "school")


if __name__ == "__main__":
    main()
