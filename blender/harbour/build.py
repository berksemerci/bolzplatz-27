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
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "godot", "art", "models", "harbour")
BUILD = os.path.join(ROOT, "blender", "build", "harbour")
TIMES = ["day", "evening", "night"]


def options():
    given = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="build.py")
    parser.add_argument("what", nargs="?", default="all", choices=["all", "textures", "models", "extras"])
    parser.add_argument("--time", default="all", choices=["all", *TIMES])
    parser.add_argument("--samples", type=int, default=512)
    parser.add_argument("--size", type=int, default=2048)
    parser.add_argument("--out", default=OUT)
    return parser.parse_args(given)


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def finish(kit, which):
    """Turns a kit into an object with its edges rounded for good."""
    thing = kit.mesh()
    bpy.context.view_layer.objects.active = thing
    thing.select_set(True)
    bpy.ops.object.modifier_apply(modifier="weigh")
    thing.select_set(False)
    thing["set"] = which
    return {"thing": thing, "charts": kit.charts, "triangles": kit.triangles(), "kit": kit}


def export(things, path):
    """Writes objects as glb: positions, normals, both UV sets and the look."""
    for o in bpy.context.scene.objects:
        o.select_set(False)
    for t in things:
        mesh = t["thing"].data
        mesh.materials.clear()
        for name in ("Bounce", "chart"):
            if name in mesh.attributes:
                mesh.attributes.remove(mesh.attributes[name])
        mesh.uv_layers["UVMap"].active_render = True
        mesh.color_attributes.active_color = mesh.color_attributes["Look"]
        mesh.color_attributes.render_color_index = 0
        t["thing"].select_set(True)
        if "set" in t["thing"]:
            del t["thing"]["set"]
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_materials="NONE", export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True,
                              export_animations=False, export_yup=True, export_tangents=False)
    print("wrote %s, %d KB, %d triangles" % (path, os.path.getsize(path) // 1024,
                                            sum(t["triangles"] for t in things)))


def models(o):
    import bake
    import place
    with open(os.path.join(BUILD, "means.json"), encoding="utf8") as file:
        means = json.load(file)
    start()
    things = [finish(kit, which) for kit, which in place.build()]
    for t in things:
        print("%-10s %7d triangles %5d charts" % (t["thing"].name, t["triangles"], len(t["charts"])))
        bake._bounce_colours(t["thing"], means)
    others = place.stand_ins()
    for thing in others:
        bake._bounce_colours(thing, means) if "Look" in thing.data.attributes else None
    for t in things:
        t["tall"] = t["thing"].name in place.TALL
    times = TIMES if o.time == "all" else [o.time]
    corners = {}
    for i, time in enumerate(times):
        light, seen = bake.bake(things, time, o.size, o.samples, BUILD, others, i > 0, place.lamps())
        bake.write_map(light, seen, os.path.join(o.out, "light_%s.webp" % time),
                       1 if time == "day" else 2)
        corners[time] = [bake.corners(t["thing"]) for t in things]
    # Every time of day has its own UV set, in this order.
    for time in TIMES:
        found = corners.get(time, corners[times[0]])
        for t, uv in zip(things, found):
            layers = t["thing"].data.uv_layers
            name = "Light" if time == "day" else time
            layer = layers[name] if name in layers else layers.new(name=name)
            layer.data.foreach_set("uv", uv)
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
    with open(os.path.join(BUILD, "means.json"), encoding="utf8") as file:
        means = json.load(file)
    start()
    things = [finish(kit, "things") for kit in place.extras()]
    for i, t in enumerate(things):
        bake._bounce_colours(t["thing"], means)
        t["thing"].location.x = i * 60.0
    bpy.ops.mesh.primitive_plane_add(size=1000.0, location=(0.0, 0.0, -0.03))
    ground = bpy.context.object
    ground.data.attributes.new("Bounce", "FLOAT_COLOR", "FACE").data[0].color = (0.2, 0.19, 0.18, 1.0)
    bpy.context.view_layer.update()
    bake.bake(things, "day", o.size, o.samples, BUILD, [ground])
    bpy.data.objects.remove(ground)
    for t in things:
        t["thing"].location.x = 0.0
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
