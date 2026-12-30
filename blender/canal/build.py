# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes everything the banks of the canal are built of.

    blender -b --factory-startup -P blender/canal/build.py

writes into godot/art/models/canal/. It uses the kit, the materials and the
bake of the harbour (blender/harbour/).

Only a part, while working on it:

    blender -b --factory-startup -P blender/canal/build.py -- wear
    blender -b --factory-startup -P blender/canal/build.py -- models --samples 64
"""
import argparse
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "harbour"))
sys.path.insert(0, HERE)

import numpy as np  # noqa: E402

import making  # noqa: E402
import spots as p  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "godot", "art", "models", "canal")
BUILD = os.path.join(ROOT, "blender", "build", "canal")
SHARED = os.path.join(ROOT, "blender", "build", "harbour")


def options():
    given = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="build.py")
    parser.add_argument("what", nargs="?", default="all", choices=["all", "wear", "models"])
    parser.add_argument("--samples", type=int, default=512)
    parser.add_argument("--size", type=int, default=2048)
    parser.add_argument("--times", default=",".join(making.TIMES))
    parser.add_argument("--out", default=OUT)
    return parser.parse_args(given)


def light_place(mesh):
    """Six numbers a, b, c, d, e, f: the island at x, z of the game has its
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
    print("light of the island, off by", np.abs(a @ found - uv).max())
    return [round(float(v), 7) for v in found.T.ravel()]


def shore_map(things, path):
    """How near a hull, a reed or a wall is for every place on the water: 1
    where they meet, less and less up to a few metres away."""
    import noise
    import textures
    x0, z0, wide, deep = p.BASIN
    across, down = 1024, 128
    seeds = np.zeros((down, across))
    for thing in things:
        points = np.empty(len(thing.data.vertices) * 3, dtype=np.float32)
        thing.data.vertices.foreach_get("co", points)
        points = points.reshape(-1, 3)
        edges = np.empty(len(thing.data.edges) * 2, dtype=np.int32)
        thing.data.edges.foreach_get("vertices", edges)
        a, b = points[edges.reshape(-1, 2)].transpose(1, 0, 2)
        low = np.maximum(a[:, 2], b[:, 2]) < p.WATER + 0.06
        for t in np.linspace(0.0, 1.0, 24):
            at = a[low] * (1 - t) + b[low] * t
            i = ((at[:, 0] - x0) / wide * across).astype(int)
            j = ((-at[:, 1] - z0) / deep * down).astype(int)
            inside = (i >= 0) & (i < across) & (j >= 0) & (j < down)
            seeds[j[inside], i[inside]] = 1.0
    seeds[int((p.EDGE - z0) / deep * down):] = 1.0
    seeds[:int((p.FAR_EDGE - z0) / deep * down) + 1] = 1.0
    room = np.pad(seeds, ((448, 448), (0, 0)), mode="edge")
    near = np.zeros_like(room)
    for radius, share in ((1.4, 0.5), (4.0, 0.3), (10.0, 0.2)):
        near += share * np.clip(noise.blur(room, radius) / 0.4, 0.0, 1.0)
    near = np.maximum(near[448:-448], seeds)
    textures.save(np.stack([near] * 3 + [np.ones_like(near)], -1).astype(np.float32), path, 90)


def models(o):
    import bake
    import together
    colours = making.means(SHARED)
    making.start()
    things = [making.finish(kit, which) for kit, which in together.build()]
    for t in things:
        print("%-10s %7d triangles %5d charts" % (t["thing"].name, t["triangles"], len(t["charts"])))
        bake._bounce_colours(t["thing"], colours)
    making.bake_times(things, together.stand_ins(), together.lamps(), o.times.split(","), o.size, o.samples, o.out,
                      BUILD,
                      together.TALL)
    shore_map([t["thing"] for t in things if t["thing"].name == "Boats"], os.path.join(o.out, "shore.webp"))
    with open(os.path.join(o.out, "places.json"), "w", encoding="utf8", newline="\n") as file:
        json.dump({"light": light_place(things[0]["thing"].data), **together.tufts()}, file, separators=(",", ":"))
    making.export(things, os.path.join(o.out, "canal.glb"))
    making.compact(os.path.join(o.out, "canal.glb"))


def wear(o):
    import textures
    import traces
    textures.save(traces.paint().astype(np.float32), os.path.join(o.out, "wear.webp"), 88)


def main():
    o = options()
    os.makedirs(BUILD, exist_ok=True)
    os.makedirs(o.out, exist_ok=True)
    if o.what in ("all", "wear"):
        wear(o)
    if o.what in ("all", "models"):
        models(o)


if __name__ == "__main__":
    main()
