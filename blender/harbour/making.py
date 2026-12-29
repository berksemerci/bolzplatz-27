# SPDX-License-Identifier: GPL-2.0-or-later
"""The way from kits to a file of the game, the same for every place that is
made like the harbour. Imported by the build.py of each."""
import json
import os
import struct

import bpy
import numpy as np

TIMES = ["day", "evening", "night"]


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
