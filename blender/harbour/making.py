# SPDX-License-Identifier: GPL-2.0-or-later
"""The way from kits to a file of the game, the same for every place that is
made like the harbour. Imported by the build.py of each."""
import argparse
import json
import os
import struct
import sys

import bpy
import numpy as np

TIMES = ["day", "evening", "night"]
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
## What is only needed on the way, among it the mean colours of the materials.
NOTES = os.path.join(ROOT, "blender", "build")


def options(called, parts=()):
    """What was asked for behind "--": `what` is one of `parts` or all, --time
    bakes the light of one time only, for a quick look, and the models then
    carry it for every time of day."""
    given = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="build.py")
    parser.add_argument("what", nargs="?", default="all", choices=["all", *parts])
    parser.add_argument("--samples", type=int, default=512, help="rays for a pixel of the light map")
    parser.add_argument("--size", type=int, default=2048, help="pixels of the light map")
    parser.add_argument("--time", default="all", choices=["all", *TIMES])
    parser.add_argument("--out", default=os.path.join(ROOT, "godot", "art", "models", called))
    o = parser.parse_args(given)
    o.times = TIMES if o.time == "all" else [o.time]
    o.notes = os.path.join(NOTES, called)
    for folder in (o.out, o.notes):
        os.makedirs(folder, exist_ok=True)
    return o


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


def compact(path):
    """Writes the corners' colours of a glb with 8 bits instead of 16, which is
    all they hold, and its indices as short as they can be."""
    with open(path, "rb") as file:
        raw = file.read()
    size = struct.unpack_from("<I", raw, 12)[0]
    head, data = json.loads(raw[20:20 + size]), raw[28 + size:]
    out, views = bytearray(), []
    kinds = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
    wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
    colours = {p["attributes"].get("COLOR_0") for m in head["meshes"] for p in m["primitives"]}
    indices = {p["indices"] for m in head["meshes"] for p in m["primitives"]}
    for i, a in enumerate(head["accessors"]):
        view = head["bufferViews"][a["bufferView"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        many = a["count"] * wide[a["type"]]
        values = np.frombuffer(data, kinds[a["componentType"]], many, start)
        if i in colours and a["componentType"] == 5123:
            values = np.round(values / 257.0).astype(np.uint8)
            a["componentType"] = 5121
        if i in indices and a["componentType"] == 5125 and values.max() < 65535:
            values = values.astype(np.uint16)
            a["componentType"] = 5123
        out += b"\0" * (-len(out) % 4)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": values.nbytes,
                      "target": 34963 if i in indices else 34962})
        a["bufferView"] = i
        a.pop("byteOffset", None)
        out += values.tobytes()
    out += b"\0" * (-len(out) % 4)
    head["bufferViews"], head["buffers"] = views, [{"byteLength": len(out)}]
    text = json.dumps(head, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as file:
        file.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)))
        file.write(struct.pack("<I4s", len(text), b"JSON") + text)
        file.write(struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))
    print("made it %d KB" % (os.path.getsize(path) // 1024))


def means(folder):
    """The mean colour of every material, written down when they are painted."""
    path = os.path.join(folder, "means.json")
    if not os.path.exists(path):
        import textures
        textures.make_all(folder, folder)
    with open(path, encoding="utf8") as file:
        return json.load(file)


def bake_times(things, others, lamps, times, size, samples, out, notes, tall=(),
               called="light"):
    """Bakes the light of `times` into a map each, `called`_<time>.webp, and
    into the corners of small things. `tall` are the names of things that
    throw no shadow in the evening."""
    import bake
    for t in things:
        t["tall"] = t["thing"].name in tall
    corners = {}
    for i, time in enumerate(times):
        light, seen = bake.bake(things, time, size, samples, notes, others, i > 0, lamps)
        bake.write_map(light, seen, os.path.join(out, "%s_%s.webp" % (called, time)),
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


def light_place(mesh):
    """Six numbers a, b, c, d, e, f: the ground at x, z of the game has its
    light at (a x + b z + c, d x + e z + f) on the light map. It is that of
    the first chart, on which all grass has to stand."""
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
    print("light of the ground, off by", np.abs(a @ found - uv).max())
    return [round(float(v), 7) for v in found.T.ravel()]


def make_place(o, place, called):
    """Builds what stands still at a place, bakes its light and writes
    `called`.glb, the light maps and places.json. `place` is a module with
    - build(): the kits with the set of materials each uses, the ground first;
    - lamps(): where light comes from at night, and how strong;
    - stand_ins(): what throws light without being part of the place;
    - TALL: the names of kits that throw no shadow in the evening;
    - tufts(): where grass grows, for places.json, if there is any.
    Returns the things as they were written."""
    import bake
    colours = means(os.path.join(NOTES, "harbour"))
    start()
    things = [finish(kit, which) for kit, which in place.build()]
    for t in things:
        print("%-10s %7d triangles %5d charts" % (t["thing"].name, t["triangles"], len(t["charts"])))
        bake._bounce_colours(t["thing"], colours)
    bake_times(things, place.stand_ins(), place.lamps(), o.times, o.size, o.samples, o.out, o.notes, place.TALL)
    if hasattr(place, "tufts"):
        with open(os.path.join(o.out, "places.json"), "w", encoding="utf8", newline="\n") as file:
            json.dump({"light": light_place(things[0]["thing"].data), **place.tufts()}, file, separators=(",", ":"))
    export(things, os.path.join(o.out, called + ".glb"))
    compact(os.path.join(o.out, called + ".glb"))
    return things


def shore_map(o, things, names, basin, level, banks=(), down=128,
              reach=((1.4, 0.5), (4.0, 0.3), (10.0, 0.2)), full=0.4):
    """Writes shore.webp: how near a hull, a reed or a wall is for every place
    on the water, 1 where they meet, less and less up to a few metres away.
    `names` are the things that stand in the water, `basin` is the part the
    map covers (x, z, width, depth), `level` the height of the water and
    `banks` the z of its far and of its near bank where it is a strip."""
    import noise
    import textures
    x0, z0, wide, deep = basin
    across = 1024
    seeds = np.zeros((down, across))
    for thing in (t["thing"] for t in things if t["thing"].name in names):
        points = np.empty(len(thing.data.vertices) * 3, dtype=np.float32)
        thing.data.vertices.foreach_get("co", points)
        points = points.reshape(-1, 3)
        edges = np.empty(len(thing.data.edges) * 2, dtype=np.int32)
        thing.data.edges.foreach_get("vertices", edges)
        a, b = points[edges.reshape(-1, 2)].transpose(1, 0, 2)
        low = np.maximum(a[:, 2], b[:, 2]) < level + 0.06
        for t in np.linspace(0.0, 1.0, 24):
            at = a[low] * (1 - t) + b[low] * t
            i = ((at[:, 0] - x0) / wide * across).astype(int)
            j = ((-at[:, 1] - z0) / deep * down).astype(int)
            inside = (i >= 0) & (i < across) & (j >= 0) & (j < down)
            seeds[j[inside], i[inside]] = 1.0
    if banks:
        seeds[int((banks[1] - z0) / deep * down):] = 1.0
        seeds[:int((banks[0] - z0) / deep * down) + 1] = 1.0
    # Blurred with room around it, because the blur goes round the edges.
    above = (across - down) // 2
    room = np.pad(seeds, ((above, across - down - above), (0, 0)), mode="edge")
    near = np.zeros_like(room)
    for radius, share in reach:
        near += share * np.clip(noise.blur(room, radius) / full, 0.0, 1.0)
    near = np.maximum(near[above:above + down], seeds)
    textures.save(np.stack([near] * 3 + [np.ones_like(near)], -1).astype(np.float32),
                  os.path.join(o.out, "shore.webp"), 90)


def save_wear(o, wear):
    """Writes the map of what years of use have left on the ground."""
    import textures
    textures.save(np.asarray(wear, dtype=np.float32), os.path.join(o.out, "wear.webp"), 88)


def bake_apart(kits, colours, size, samples, notes):
    """Bakes things that are placed in the game, each alone on open ground."""
    import bake
    things = [finish(kit, "things") for kit in kits]
    for i, t in enumerate(things):
        bake._bounce_colours(t["thing"], colours)
        t["thing"].location.x = i * 60.0
    bpy.ops.mesh.primitive_plane_add(size=3000.0, location=(0.0, 0.0, -0.03))
    ground = bpy.context.object
    ground.data.attributes.new("Bounce", "FLOAT_COLOR", "FACE").data[0].color = (0.2, 0.19, 0.18, 1.0)
    bpy.context.view_layer.update()
    bake.bake(things, "day", size, samples, notes, [ground])
    bpy.data.objects.remove(ground)
    for t in things:
        t["thing"].location.x = 0.0
    return things


def make_apart(o, kits, called, lamps=(), heights=None):
    """Things the game puts up somewhere or moves: each is baked alone on open
    ground, for every time of day, and carries all its light in its corners.
    `heights` says how far above the ground each hangs, `lamps` what shines
    on them, seen from their feet. Writes `called`.glb."""
    import bake
    colours = means(os.path.join(NOTES, "harbour"))
    start()
    things = [finish(kit, "things") for kit in kits]
    heights = heights or [0.0] * len(things)
    apart = 200.0
    for i, t in enumerate(things):
        bake._bounce_colours(t["thing"], colours)
        t["thing"].location = (i * apart, 0.0, heights[i])
    bpy.ops.mesh.primitive_plane_add(size=20000.0, location=(0.0, 0.0, -0.03))
    ground = bpy.context.object
    ground.data.attributes.new("Bounce", "FLOAT_COLOR", "FACE").data[0].color = (0.2, 0.19, 0.18, 1.0)
    bpy.context.view_layer.update()
    everywhere = [((at[0] + i * apart, at[1], at[2]), power) for i in range(len(things)) for at, power in lamps]
    found = {}
    for i, time in enumerate(o.times):
        bake.bake(things, time, o.size, o.samples, o.notes, [ground], i > 0, everywhere)
        found[time] = [bake.corners(t["thing"]) for t in things]
    for time in TIMES:
        for t, uv in zip(things, found.get(time, found[o.times[0]])):
            layers = t["thing"].data.uv_layers
            name = "Light" if time == "day" else time
            layer = layers[name] if name in layers else layers.new(name=name)
            layer.data.foreach_set("uv", uv)
    bpy.data.objects.remove(ground)
    for t in things:
        t["thing"].location = (0.0, 0.0, 0.0)
        print("%-10s %7d triangles" % (t["thing"].name, t["triangles"]))
    export(things, os.path.join(o.out, called + ".glb"))
    compact(os.path.join(o.out, called + ".glb"))
    return things
