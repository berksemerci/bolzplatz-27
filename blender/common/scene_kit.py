# SPDX-License-Identifier: GPL-2.0-or-later
"""Setting up Blender from a script: an empty scene, Cycles on the graphics
card, materials made of pictures or colours, baking, and writing a glb.
"""

import os

import bpy
import numpy as np


def empty_scene(samples=64):
    """Clears everything and returns the scene, ready for Cycles."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.device = "CPU"
    preferences = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA", "HIP", "METAL", "ONEAPI"):
        try:
            preferences.compute_device_type = kind
        except TypeError:
            continue
        preferences.get_devices()
        if any(d.type == kind for d in preferences.devices):
            for d in preferences.devices:
                d.use = d.type == kind
            scene.cycles.device = "GPU"
            break
    return scene


def mesh_object(name, vertices, faces, smooth=True):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in vertices], [], [tuple(f) for f in faces])
    mesh.validate()
    mesh.update()
    if smooth:
        mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), bool))
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    return thing


def coordinates(mesh):
    co = np.empty(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", co)
    return co.reshape(-1, 3)


def set_point_colours(mesh, name, colours):
    """Gives every vertex a colour, written as light."""
    layer = mesh.color_attributes.new(name, "FLOAT_COLOR", "POINT")
    rgba = np.ones((len(mesh.vertices), 4), np.float32)
    rgba[:, :colours.shape[1]] = colours
    layer.data.foreach_set("color", rgba.ravel())


def attribute_material(name, attribute):
    """A material whose colour comes from a colour attribute."""
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    source = nodes.new("ShaderNodeVertexColor")
    source.layer_name = attribute
    links.new(source.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
    return material


def activate(target, sources=()):
    for thing in bpy.context.view_layer.objects:
        thing.select_set(False)
    for thing in sources:
        thing.select_set(True)
    target.select_set(True)
    bpy.context.view_layer.objects.active = target


def bake(target, kind, size, sources=(), reach=0.01, samples=16, margin=8):
    """Bakes into a new picture over the active UV map of `target` and returns
    it as an array, first row at the top. Colours come back as light."""
    w, h = size if isinstance(size, tuple) else (size, size)
    image = bpy.data.images.new("bake", w, h, float_buffer=True)
    image.colorspace_settings.name = "Non-Color"
    if not target.data.materials:
        material = bpy.data.materials.new("bake")
        material.use_nodes = True
        target.data.materials.append(material)
    for material in target.data.materials:
        node = material.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = image
        node.name = "bake target"
        material.node_tree.nodes.active = node
    scene = bpy.context.scene
    scene.cycles.samples = samples
    activate(target, sources)
    options = dict(type=kind, margin=margin, use_selected_to_active=bool(sources))
    if sources:
        options.update(cage_extrusion=reach, max_ray_distance=reach * 2.5)
    if kind == "DIFFUSE":
        options["pass_filter"] = {"COLOR"}
    bpy.ops.object.bake(**options)
    pixels = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(pixels)
    for material in target.data.materials:
        material.node_tree.nodes.remove(material.node_tree.nodes["bake target"])
    bpy.data.images.remove(image)
    return pixels.reshape(h, w, 4)[::-1, :, :3]


def write_glb(path, things):
    """Writes objects without pictures; the game gives them its materials."""
    activate(things[0], things)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=True, export_yup=True,
        export_apply=True, export_materials="EXPORT", export_image_format="NONE",
        export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_animations=False,
        export_tangents=False)
    triangles = sum(sum(len(p.vertices) - 2 for p in t.data.polygons) for t in things)
    print("wrote %s, %d KB, %d triangles before modifiers" % (
        os.path.basename(path), os.path.getsize(path) // 1024, triangles))
