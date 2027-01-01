# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the town park: lawns, paths, a pond, a bandstand, trees and flowers.

    blender -b --factory-startup -P blender/park/build.py

writes into godot/art/models/park/. It uses the kit, the materials and the
bake of the harbour (blender/harbour/) and parts of the canal, the lot and
the terraces.

Only a part, while working on it:

    blender -b --factory-startup -P blender/park/build.py -- wear
    blender -b --factory-startup -P blender/park/build.py -- extras
    blender -b --factory-startup -P blender/park/build.py -- seasons
    blender -b --factory-startup -P blender/park/build.py -- models --samples 64
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for _place in ("terraces", "lot", "canal", "harbour"):
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), _place))
sys.path.insert(0, HERE)

import making  # noqa: E402
import parkland  # noqa: E402
import trodden  # noqa: E402
import walks as w  # noqa: E402


def extras(o):
    """Trees and flowers, which the game puts up in many copies."""
    import bake
    making.start()
    things = []
    for wood, leaves in parkland.growing():
        for kit, open_ in ((wood, None), (leaves, leaves.open)):
            if kit is not None:
                things.append(making.finish(kit, "things"))
                bake.light_simply(things[-1]["thing"], open_)
    things += [making.finish(kit, "things") for kit in parkland.plants()]
    for t in things:
        print("%-14s %7d triangles" % (t["thing"].name, t["triangles"]))
    path = os.path.join(o.out, "extras.glb")
    making.export(things, path)
    making.compact(path)


def main():
    o = making.options("park", ("wear", "extras", "seasons", "models"))
    if o.what in ("all", "wear"):
        making.save_wear(o, trodden.paint())
    if o.what in ("all", "extras"):
        extras(o)
    if o.what in ("all", "seasons"):
        # Each park has one of the two: its lamps shine on them where they stand.
        making.make_apart(o, [parkland.summer(), parkland.winter()], "seasons", parkland.lamps())
    if o.what in ("all", "models"):
        things = making.make_place(o, parkland, "park")
        making.shore_map(o, things, ("Shore", "ShoreWalls"), w.BASIN, w.WATER, (), 768,
                         ((4.0, 0.5), (12.0, 0.3), (30.0, 0.2)), 0.16)


if __name__ == "__main__":
    main()
