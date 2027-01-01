# SPDX-License-Identifier: GPL-2.0-or-later
"""Builds the Old Harbour: its textures, its models and their light.

    blender -b --factory-startup -P blender/harbour/build.py -- [what] [options]

`what` is one of
    all        everything, in the order below (the default)
    textures   the two sets of materials (20 seconds)
    models     the harbour and its light (five minutes on a graphics card)
    extras     trees, cars and whatever else is placed in the game

Options: --time day|evening|night   bake this light only, for a quick look;
                              the models then carry it for every time of day
         --samples N          rays for a pixel of the light map (512)
         --size N             pixels of the light map (2048)

Everything goes to godot/art/models/harbour/; blender/build/ takes what is
only needed on the way.
"""
import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from making import TIMES, bake_apart, bake_times, export, finish, means, shore_map, start  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "godot", "art", "models", "harbour")
BUILD = os.path.join(ROOT, "blender", "build", "harbour")


def options():
    given = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="build.py")
    parser.add_argument("what", nargs="?", default="all", choices=["all", "textures", "models", "extras"])
    parser.add_argument("--time", default="all", choices=["all", *TIMES])
    parser.add_argument("--samples", type=int, default=512)
    parser.add_argument("--size", type=int, default=2048)
    parser.add_argument("--out", default=OUT)
    return parser.parse_args(given)


def models(o):
    import bake
    import place
    import plan
    colours = means(BUILD)
    start()
    things = [finish(kit, which) for kit, which in place.build()]
    for t in things:
        print("%-10s %7d triangles %5d charts" % (t["thing"].name, t["triangles"], len(t["charts"])))
        bake._bounce_colours(t["thing"], colours)
    bake_times(things, place.stand_ins(), place.lamps(), TIMES if o.time == "all" else [o.time],
               o.size, o.samples, o.out, BUILD, place.TALL)
    shore_map(o, things, ("Boats", "Shore"), plan.BASIN, plan.WATER, (plan.FAR_EDGE, plan.EDGE), 512,
              ((1.6, 0.45), (5.0, 0.3), (16.0, 0.25)), 0.35)
    export(things, os.path.join(o.out, "harbour.glb"))


def extras(o):
    """Things that are placed in the game: each baked alone on open ground."""
    import bake
    import place
    import trees
    trees.picture(o.out)
    start()
    things = bake_apart(place.extras(), means(BUILD), o.size, o.samples, BUILD)
    for wood, leaves in place.growing():
        for kit, open_ in ((wood, None), (leaves, leaves.open)):
            t = finish(kit, "things")
            bake.light_simply(t["thing"], open_)
            things.append(t)
    for t in things:
        print("%-10s %7d triangles" % (t["thing"].name, t["triangles"]))
    export(things, os.path.join(o.out, "extras.glb"))


def main():
    o = options()
    if o.what in ("all", "textures"):
        import textures
        textures.make_all(o.out, BUILD)
    if o.what in ("all", "models"):
        models(o)
    if o.what in ("all", "extras"):
        extras(o)


if __name__ == "__main__":
    main()
