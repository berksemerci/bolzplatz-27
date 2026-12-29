# SPDX-License-Identifier: GPL-2.0-or-later
"""The floodlight masts of an empty lot that is built up.

    blender -b --factory-startup -P blender/lights/build.py

Writes godot/art/models/lights/masts.glb with the parts that
match/floodlights_view.gd puts up. They are made with the tools of the stands
(blender/stands/kit.py) and drawn with their tiles. The foot of a mast is at the
origin, and its lamps look along positive z.

    Timber1, Timber2   the first four masts: an old telegraph pole, twice
    Stay               the wire that holds one of those where there is room
    Steel              galvanised, with four strong lamps
    Lattice            with a platform and twelve lamps
"""

import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "stands"))
sys.path.insert(0, os.path.join(ROOT, "blender", "lights"))
import kit  # noqa: E402
import masts  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "lights")


def main():
    parts = {"Timber1": masts.timber(0), "Timber2": masts.timber(1), "Stay": masts.stay(),
             "Steel": masts.steel(), "Lattice": masts.lattice()}
    for name, shape in parts.items():
        kit.check(name, shape)
        kit.shade(shape)
        room = (-0.6, 0.6, 2.0, 3.2) if name == "Stay" else (-0.9, 0.9, -0.9, 0.9)
        kit.shade_on_ground(shape, kit.tree([(shape, 0.0)]), *room, 0.15, 1.2, 0.7)
    kit.write(os.path.join(OUT, "masts.glb"), parts)


if __name__ == "__main__":
    main()
