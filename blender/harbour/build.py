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

from making import TIMES, bake_apart, bake_times, export, finish, means, start  # noqa: E402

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
    colours = means(BUILD)
    start()
    things = [finish(kit, which) for kit, which in place.build()]
    for t in things:
        print("%-10s %7d triangles %5d charts" % (t["thing"].name, t["triangles"], len(t["charts"])))
        bake._bounce_colours(t["thing"], colours)
    bake_times(things, place.stand_ins(), place.lamps(), TIMES if o.time == "all" else [o.time],
               o.size, o.samples, o.out, BUILD, place.TALL)
    shore_map([t["thing"] for t in things if t["thing"].name in ("Boats", "Shore")],
              os.path.join(o.out, "shore.webp"))
    export(things, os.path.join(o.out, "harbour.glb"))


def shore_map(things, path):
    """How near a hull, a pile or a wall is for every place on the water: 1
    where they meet, less and less up to a few metres away."""
    import numpy as np
    import noise
    import plan
    import textures
    x0, z0, wide, deep = plan.BASIN
    across, down = 1024, 512
    seeds = np.zeros((down, across))
    for thing in things:
        points = np.empty(len(thing.data.vertices) * 3, dtype=np.float32)
        thing.data.vertices.foreach_get("co", points)
        points = points.reshape(-1, 3)
        edges = np.empty(len(thing.data.edges) * 2, dtype=np.int32)
        thing.data.edges.foreach_get("vertices", edges)
        a, b = points[edges.reshape(-1, 2)].transpose(1, 0, 2)
        low = np.maximum(a[:, 2], b[:, 2]) < plan.WATER + 0.06
        for t in np.linspace(0.0, 1.0, 24):
            at = a[low] * (1 - t) + b[low] * t
            i = ((at[:, 0] - x0) / wide * across).astype(int)
            j = ((-at[:, 1] - z0) / deep * down).astype(int)
            inside = (i >= 0) & (i < across) & (j >= 0) & (j < down)
            seeds[j[inside], i[inside]] = 1.0
    seeds[int((plan.EDGE - z0) / deep * down):] = 1.0
    seeds[:int((plan.FAR_EDGE - z0) / deep * down) + 1] = 1.0
    # Blurred with room around it, because the blur goes round the edges.
    room = np.pad(seeds, ((256, 256), (0, 0)), mode="edge")
    near = np.zeros_like(room)
    for radius, share in ((1.6, 0.45), (5.0, 0.3), (16.0, 0.25)):
        soft = noise.blur(room, radius)
        near += share * np.clip(soft / 0.35, 0.0, 1.0)
    near = np.maximum(near[256:-256], seeds)
    textures.save(np.repeat(np.stack([near] * 3 + [np.ones_like(near)], -1)[None], 1, 0)[0]
                  .astype(np.float32), path, 90)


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
