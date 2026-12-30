# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the streets of terraced houses, the green between them and a mill.

    blender -b --factory-startup -P blender/terraces/build.py

writes into godot/art/models/terraces/. It uses the kit, the materials and
the bake of the harbour (blender/harbour/) and parts of the canal and the lot
(blender/canal/, blender/lot/).

Only a part, while working on it:

    blender -b --factory-startup -P blender/terraces/build.py -- wear
    blender -b --factory-startup -P blender/terraces/build.py -- mill
    blender -b --factory-startup -P blender/terraces/build.py -- models --samples 64
"""
import argparse
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for _place in ("lot", "canal", "harbour"):
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), _place))
sys.path.insert(0, HERE)

import numpy as np  # noqa: E402

import making  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "godot", "art", "models", "terraces")
BUILD = os.path.join(ROOT, "blender", "build", "terraces")
SHARED = os.path.join(ROOT, "blender", "build", "harbour")


def options():
    given = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="build.py")
    parser.add_argument("what", nargs="?", default="all", choices=["all", "wear", "mill", "models"])
    parser.add_argument("--samples", type=int, default=512)
    parser.add_argument("--size", type=int, default=2048)
    parser.add_argument("--times", default=",".join(making.TIMES))
    parser.add_argument("--out", default=OUT)
    return parser.parse_args(given)


def light_place(mesh):
    """Six numbers a, b, c, d, e, f: the green at x, z of the game has its
    light at (a x + b z + c, d x + e z + f) on the light map."""
    points = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
    mesh.vertices.foreach_get("co", points)
    vertex = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", vertex)
    uv = np.empty(len(mesh.loops) * 2, dtype=np.float32)
    mesh.uv_layers["Light"].data.foreach_get("uv", uv)
    chart = np.empty(len(mesh.polygons), dtype=np.int32)
    mesh.attributes["chart"].data.foreach_get("value", chart)
    sizes = np.empty(len(mesh.polygons), dtype=np.int32)
    mesh.polygons.foreach_get("loop_total", sizes)
    mine = np.repeat(chart, sizes) == 0
    at = points.reshape(-1, 3)[vertex][mine][:, :2] * (1.0, -1.0)
    uv = uv.reshape(-1, 2)[mine]
    # The game counts v from the top.
    uv = np.stack([uv[:, 0], 1.0 - uv[:, 1]], -1)
    a = np.c_[at, np.ones(len(at))]
    found, _, _, _ = np.linalg.lstsq(a, uv, rcond=None)
    print("light of the green, off by", np.abs(a @ found - uv).max())
    return [round(float(v), 7) for v in found.T.ravel()]


def models(o):
    import bake
    import gathered
    colours = making.means(SHARED)
    making.start()
    things = [making.finish(kit, which) for kit, which in gathered.build()]
    for t in things:
        print("%-10s %7d triangles %5d charts" % (t["thing"].name, t["triangles"], len(t["charts"])))
        bake._bounce_colours(t["thing"], colours)
    making.bake_times(things, gathered.stand_ins(), gathered.lamps(), o.times.split(","), o.size, o.samples, o.out,
                      BUILD, gathered.TALL)
    with open(os.path.join(o.out, "places.json"), "w", encoding="utf8", newline="\n") as file:
        json.dump({"light": light_place(things[0]["thing"].data), **gathered.tufts()}, file, separators=(",", ":"))
    making.export(things, os.path.join(o.out, "terraces.glb"))
    making.compact(os.path.join(o.out, "terraces.glb"))


def windmill(o):
    """The mill and its sails, which the game puts up: each baked alone on
    open ground, with the lamps of the street that are near the mill."""
    import bpy
    import bake
    import gathered
    import mill
    colours = making.means(SHARED)
    making.start()
    things = [making.finish(kit, "things") for kit in gathered.mill_kits()]
    for i, t in enumerate(things):
        bake._bounce_colours(t["thing"], colours)
        # The sails are modelled around their hub, which is high above ground.
        t["thing"].location = (i * 200.0, 0.0, i * mill.HUB[0])
    bpy.ops.mesh.primitive_plane_add(size=3000.0, location=(0.0, 0.0, -0.03))
    ground = bpy.context.object
    ground.data.attributes.new("Bounce", "FLOAT_COLOR", "FACE").data[0].color = (0.2, 0.19, 0.18, 1.0)
    bpy.context.view_layer.update()
    # The mill has no light map: its corners carry the light of all times.
    found = []
    for i, time in enumerate(making.TIMES):
        bake.bake(things, time, o.size, o.samples, BUILD, [ground], i > 0, gathered.mill_lamps())
        found.append([bake.corners(t["thing"]) for t in things])
    for time, corners in zip(making.TIMES, found):
        for t, uv in zip(things, corners):
            layers = t["thing"].data.uv_layers
            name = "Light" if time == "day" else time
            layer = layers[name] if name in layers else layers.new(name=name)
            layer.data.foreach_set("uv", uv)
    bpy.data.objects.remove(ground)
    for t in things:
        t["thing"].location = (0.0, 0.0, 0.0)
    for t in things:
        print("%-10s %7d triangles" % (t["thing"].name, t["triangles"]))
    making.export(things, os.path.join(o.out, "mill.glb"))
    making.compact(os.path.join(o.out, "mill.glb"))


def wear(o):
    import textures
    import worn
    textures.save(worn.paint().astype(np.float32), os.path.join(o.out, "wear.webp"), 88)


def main():
    o = options()
    os.makedirs(BUILD, exist_ok=True)
    os.makedirs(o.out, exist_ok=True)
    if o.what in ("all", "wear"):
        wear(o)
    if o.what in ("all", "mill"):
        windmill(o)
    if o.what in ("all", "models"):
        models(o)


if __name__ == "__main__":
    main()
