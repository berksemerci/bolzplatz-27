# SPDX-License-Identifier: GPL-2.0-or-later
"""Builds the Old Harbour: its textures, its models and their light.

    blender -b --factory-startup -P blender/harbour/build.py -- [what] [options]

`what` is one of
    all        everything, in the order below (the default)
    textures   the two sets of materials (20 seconds)
    models     the models with their light (some minutes on a graphics card)

Options: --time day|evening   the light to bake (day)
         --samples N          rays for a pixel of the light map (512)
         --size N             pixels of the light map (2048)
         --only-models        write the models with the light map that is there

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


def options():
    given = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="build.py")
    parser.add_argument("what", nargs="?", default="all", choices=["all", "textures", "models"])
    parser.add_argument("--time", default="day", choices=["day", "evening"])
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
    light, seen = bake.bake(things, o.time, o.size, o.samples, BUILD, others)
    bake.write_map(light, seen, os.path.join(o.out, "light_%s.webp" % o.time))
    export(things, os.path.join(o.out, "harbour.glb"))


def main():
    o = options()
    if o.what in ("all", "textures"):
        import textures
        textures.make_all(o.out, BUILD)
    if o.what in ("all", "models"):
        models(o)


main()
