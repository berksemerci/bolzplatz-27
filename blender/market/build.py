# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes everything the old market square is built of.

    blender -b --factory-startup -P blender/market/build.py

writes into godot/art/models/market/. It uses the kit, the materials and the
bake of the harbour (blender/harbour/), and things made for the canal, the
lot and the terraces.

Only a part, while working on it:

    blender -b --factory-startup -P blender/market/build.py -- wear
    blender -b --factory-startup -P blender/market/build.py -- models --samples 64
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for folder in ("lot", "terraces", "canal", "harbour"):
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), folder))
sys.path.insert(0, HERE)

import making  # noqa: E402
import market_gathered  # noqa: E402
import market_worn  # noqa: E402


def main():
    o = making.options("market", ("wear", "models"))
    if o.what in ("all", "wear"):
        making.save_wear(o, market_worn.paint())
    if o.what in ("all", "models"):
        making.make_place(o, market_gathered, "market")


if __name__ == "__main__":
    main()
