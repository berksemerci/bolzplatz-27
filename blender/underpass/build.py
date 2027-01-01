# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the underpass: the raised road, what is painted on its piers, and the
life below it.

    blender -b --factory-startup -P blender/underpass/build.py

writes into godot/art/models/underpass/. It uses the kit, the materials and
the bake of the harbour (blender/harbour/) and parts of the canal, the
terraces, the lot and the tram depot (blender/canal/, blender/terraces/,
blender/lot/, blender/depot/).

Only a part, while working on it:

    blender -b --factory-startup -P blender/underpass/build.py -- wear
    blender -b --factory-startup -P blender/underpass/build.py -- models --samples 64
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for _place in ("depot", "lot", "terraces", "canal", "harbour"):
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), _place))
sys.path.insert(0, HERE)

import depot_dusk  # noqa: E402
import making  # noqa: E402
import underpass_all  # noqa: E402
import underpass_glow  # noqa: E402
import underpass_worn  # noqa: E402


def main():
    o = making.options("underpass", ("wear", "models"))
    if o.what in ("all", "wear"):
        making.save_wear(o, underpass_worn.paint())
    if o.what in ("all", "models"):
        sky = underpass_glow.open_sky(os.path.join(o.out, "open_day.webp"))
        with underpass_glow.coloured(), sky, depot_dusk.more_light(underpass_all.more_light()):
            making.make_place(o, underpass_all, "underpass")


if __name__ == "__main__":
    main()
