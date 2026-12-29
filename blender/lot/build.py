# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes everything the empty lot is built of.

    blender -b --factory-startup -P blender/lot/build.py

writes into godot/art/models/lot/: lot.glb, extras.glb, the maps of its light
and of its ground, the materials of the ground and where its grass stands. It
uses the kit, the materials and the bake of the harbour (blender/harbour/).

Only a part, while working on it:

    blender -b --factory-startup -P blender/lot/build.py -- ground
    blender -b --factory-startup -P blender/lot/build.py -- models --samples 64
    blender -b --factory-startup -P blender/lot/build.py -- cleared
    blender -b --factory-startup -P blender/lot/build.py -- extras

"""
import argparse
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "harbour"))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
import numpy as np  # noqa: E402

import making  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "godot", "art", "models", "lot")
BUILD = os.path.join(ROOT, "blender", "build", "lot")
SHARED = os.path.join(ROOT, "blender", "build", "harbour")


def options():
    given = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="build.py")
    parser.add_argument("what", nargs="?", default="all", choices=["all", "ground", "models", "cleared", "extras"])
    parser.add_argument("--samples", type=int, default=512)
    parser.add_argument("--size", type=int, default=2048)
    parser.add_argument("--times", default=",".join(making.TIMES))
    parser.add_argument("--out", default=OUT)
    return parser.parse_args(given)


def ground(o):
    """Needs no graphics card, and can run beside the others."""
    import soil
    np.save(os.path.join(BUILD, "ground_map.npy"), soil.make(o.out).astype(np.float16))


def models(o):
    import bake
    import together
    colours = making.means(SHARED)
    making.start()
    things = [making.finish(kit, which) for kit, which in together.build()]
    for t in things:
        print("%-10s %7d triangles %5d charts" % (t["thing"].name, t["triangles"], len(t["charts"])))
        bake._bounce_colours(t["thing"], colours)
    making.bake_times(things, (), together.lamps(), o.times.split(","), o.size,
                      o.samples, o.out, BUILD, together.TALL)
    np.save(os.path.join(BUILD, "light_place.npy"), light_place(things[0]["thing"].data))
    making.export(things, os.path.join(o.out, "lot.glb"))
    making.compact(os.path.join(o.out, "lot.glb"))
    cleared(o)


def cleared(o):
    """The same light again as it falls once a ground is being built up and
    the junk is gone: without this its shadows would stay on the ground. The
    junk has no place on the light map, so all else keeps its own there, and
    the models serve both."""
    import bake
    import together
    colours = making.means(SHARED)
    making.start()
    things = [making.finish(kit, which) for kit, which in together.build() if kit.name != "Clutter"]
    for t in things:
        bake._bounce_colours(t["thing"], colours)
    making.bake_times(things, (), together.lamps(), o.times.split(","), o.size,
                      o.samples, o.out, os.path.join(BUILD, "cleared"), together.TALL, "cleared")


def light_place(mesh):
    """Six numbers a, b, c, d, e, f: the ground at x, z of the game has its
    light at (a x + b z + c, d x + e z + f) on the light map."""
    import layout
    points = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
    mesh.vertices.foreach_get("co", points)
    vertex = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", vertex)
    uv = np.empty(len(mesh.loops) * 2, dtype=np.float32)
    mesh.uv_layers["Light"].data.foreach_get("uv", uv)
    at = points.reshape(-1, 3)[vertex][:, :2] * (1.0, -1.0)
    # The corners of the part around the pitch come first.
    x0, z0, wide, deep = layout.MAP
    first = 4 * round(wide / 2.0) * round(deep / 2.0)
    at, uv = at[:first], uv.reshape(-1, 2)[:first]
    # The game counts v from the top.
    uv = np.stack([uv[:, 0], 1.0 - uv[:, 1]], -1)
    found, left, _, _ = np.linalg.lstsq(np.c_[at, np.ones(len(at))], uv, rcond=None)
    print("light of the ground, off by", np.abs(np.c_[at, np.ones(len(at))] @ found - uv).max())
    return found.T.ravel()


def extras(o):
    """The old tree and the tufts, which the game puts up."""
    import bake
    import together
    making.start()
    things = []
    for wood, leaves in together.growing():
        for kit, open_ in ((wood, None), (leaves, leaves.open)):
            t = making.finish(kit, "things")
            bake.light_simply(t["thing"], open_)
            things.append(t)
    for kit in together.tufts():
        things.append(making.finish(kit, "things"))
    for t in things:
        print("%-14s %7d triangles" % (t["thing"].name, t["triangles"]))
    making.export(things, os.path.join(o.out, "extras.glb"))
    making.compact(os.path.join(o.out, "extras.glb"))


def tufts(o):
    import soil
    soil.write_spots(np.load(os.path.join(BUILD, "ground_map.npy")).astype(np.float64),
                     [round(float(v), 7) for v in np.load(os.path.join(BUILD, "light_place.npy"))],
                     os.path.join(o.out, "places.json"))


def main():
    o = options()
    os.makedirs(BUILD, exist_ok=True)
    os.makedirs(o.out, exist_ok=True)
    beside = None
    if o.what == "all":
        beside = subprocess.Popen([bpy.app.binary_path, "-b", "--factory-startup", "-P",
                                   os.path.abspath(__file__), "--", "ground", "--out", o.out])
    if o.what == "ground":
        ground(o)
    if o.what in ("all", "models"):
        models(o)
    if o.what == "cleared":
        cleared(o)
    if o.what in ("all", "extras"):
        extras(o)
    if beside is not None and beside.wait() != 0:
        sys.exit("The ground could not be painted.")
    if all(os.path.exists(os.path.join(BUILD, f)) for f in ("ground_map.npy", "light_place.npy")):
        tufts(o)


if __name__ == "__main__":
    main()
