# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the allotments: plots with sheds, greenhouses, vegetables and flowers
behind the fence of the cage, and the backs of the terraces beyond the lane.

    blender -b --factory-startup -P blender/gardens/build.py

writes into godot/art/models/gardens/. It uses the kit, the materials and the
bake of the harbour (blender/harbour/) and parts of the canal, the lot, the
terraces and the park.

Only a part, while working on it:

    blender -b --factory-startup -P blender/gardens/build.py -- wear
    blender -b --factory-startup -P blender/gardens/build.py -- extras
    blender -b --factory-startup -P blender/gardens/build.py -- models --samples 64
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for _place in ("park", "terraces", "lot", "canal", "harbour"):
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), _place))
sys.path.insert(0, HERE)

import allotments  # noqa: E402
import making  # noqa: E402
import trampled  # noqa: E402


def extras(o):
    """The fruit tree and the plants, which the game puts up in many copies."""
    import bake
    making.start()
    things = []
    wood, leaves, apples = allotments.growing()
    for kit, open_ in ((wood, None), (leaves, leaves.open), (apples, None)):
        things.append(making.finish(kit, "things"))
        bake.light_simply(things[-1]["thing"], open_)
    things += [making.finish(kit, "things") for kit in allotments.plants()]
    for t in things:
        print("%-14s %7d triangles" % (t["thing"].name, t["triangles"]))
    path = os.path.join(o.out, "extras.glb")
    making.export(things, path)
    making.compact(path)


def main():
    o = making.options("gardens", ("wear", "extras", "models"))
    if o.what in ("all", "wear"):
        making.save_wear(o, trampled.paint())
    if o.what in ("all", "extras"):
        extras(o)
    if o.what in ("all", "models"):
        making.make_place(o, allotments, "gardens")


if __name__ == "__main__":
    main()
