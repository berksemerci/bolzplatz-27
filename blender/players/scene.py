# SPDX-License-Identifier: GPL-2.0-or-later
"""Small helpers around Blender: an empty scene, meshes from arrays,
materials for judging and baking, and quick pictures."""
import math
import os

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BUILD = os.path.join(ROOT, 'blender', 'build', 'players')
OUT = os.path.join(ROOT, 'godot', 'art', 'models', 'players')


def clear():
    """An empty scene that renders with Cycles, on the graphics card if there
    is one."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    p = bpy.context.preferences.addons['cycles'].preferences
    for kind in ('OPTIX', 'CUDA', 'HIP', 'METAL', 'ONEAPI'):
        try:
            p.compute_device_type = kind
            p.get_devices()
        except Exception:
            continue
        cards = [d for d in p.devices if d.type == kind]
        if cards:
            for d in p.devices:
                d.use = d.type == kind
            s.cycles.device = 'GPU'
            break
    return s


def mesh_object(name, v, f, smooth=True):
    """An object from vertices and faces. A face may be padded with -1."""
    v = np.asarray(v, float)
    if isinstance(f, np.ndarray):
        f = f.tolist()
    faces = [[i for i in q if i >= 0] for q in f]
    m = bpy.data.meshes.new(name)
    m.from_pydata(v.tolist(), [], faces)
    m.validate()
    m.update()
    if smooth:
        m.shade_smooth()
    o = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(o)
    return o


def positions(o):
    v = np.empty(len(o.data.vertices) * 3)
    o.data.vertices.foreach_get('co', v)
    return v.reshape(-1, 3)


def place(o, v):
    o.data.vertices.foreach_set('co', np.asarray(v).ravel())
    o.data.update()


def faces_of(o):
    return [list(p.vertices) for p in o.data.polygons]


def face_centres(o):
    n = len(o.data.polygons)
    c, k = np.empty(n * 3), np.empty(n * 3)
    o.data.polygons.foreach_get('center', c)
    o.data.polygons.foreach_get('normal', k)
    return c.reshape(-1, 3), k.reshape(-1, 3)


def remove(o):
    bpy.data.objects.remove(o, do_unlink=True)


def evaluated(o):
    """Applies the modifiers of an object."""
    m = bpy.data.meshes.new_from_object(
        o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    o.modifiers.clear()
    o.vertex_groups.clear()
    o.data = m
    return o


def drop_faces(o, unwanted):
    """Removes the faces for which `unwanted(centres, normals)` is true."""
    s = np.asarray(unwanted(*face_centres(o)), bool)
    b = bmesh.new()
    b.from_mesh(o.data)
    b.faces.ensure_lookup_table()
    bmesh.ops.delete(b, geom=[b.faces[i] for i in np.nonzero(s)[0]], context='FACES')
    b.to_mesh(o.data)
    b.free()
    return o


def drop_crumbs(o, fewest):
    """Removes loose pieces of fewer than `fewest` vertices."""
    b = bmesh.new()
    b.from_mesh(o.data)
    left, out = set(b.verts), []
    while left:
        todo, piece = [left.pop()], []
        while todo:
            v = todo.pop()
            piece.append(v)
            near = [e.other_vert(v) for e in v.link_edges]
            near = [w for w in near if w in left]
            left.difference_update(near)
            todo += near
        if len(piece) < fewest:
            out += piece
    bmesh.ops.delete(b, geom=out, context='VERTS')
    b.to_mesh(o.data)
    b.free()
    return o


def triangulate(o):
    b = bmesh.new()
    b.from_mesh(o.data)
    bmesh.ops.triangulate(b, faces=b.faces)
    b.to_mesh(o.data)
    b.free()
    return o


def subdivide(v, f, levels):
    """A smoother, finer copy: (vertices, normals, faces). The order depends
    on the faces alone, so two copies of one mesh stay matched."""
    o = mesh_object('fine', v, f)
    m = o.modifiers.new('s', 'SUBSURF')
    m.levels = levels
    evaluated(o)
    q = positions(o)
    n = np.empty(len(q) * 3)
    o.data.vertices.foreach_get('normal', n)
    g = faces_of(o)
    remove(o)
    return q, n.reshape(-1, 3), g


# --- materials --------------------------------------------------------------

def paint(o, colour, rough=0.6, sss=0.0, metallic=0.0):
    """One colour for the whole object."""
    m = bpy.data.materials.new(o.name)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*colour, 1)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metallic
    if sss:
        b.inputs['Subsurface Weight'].default_value = sss
        b.inputs['Subsurface Radius'].default_value = (0.008, 0.003, 0.0015)
        b.inputs['Subsurface Scale'].default_value = 1
    o.data.materials.clear()
    o.data.materials.append(m)
    return m


def paint_vertices(o, colours, rough=0.6, sss=0.0, emission=False):
    """A colour for each vertex; as light instead of paint for baking."""
    a = o.data.color_attributes.new('colour', 'FLOAT_COLOR', 'POINT')
    c = np.c_[colours, np.ones(len(colours))].astype(np.float32)
    a.data.foreach_set('color', c.ravel())
    m = paint(o, (1, 1, 1), rough, sss)
    t = m.node_tree
    n = t.nodes.new('ShaderNodeVertexColor')
    n.layer_name = 'colour'
    if emission:
        e = t.nodes.new('ShaderNodeEmission')
        t.links.new(n.outputs[0], e.inputs[0])
        t.links.new(e.outputs[0], t.nodes['Material Output'].inputs[0])
    else:
        t.links.new(n.outputs[0], t.nodes['Principled BSDF'].inputs['Base Color'])
    return m


# --- pictures ---------------------------------------------------------------

def picture(path, eye, at, fov=20.0, size=(700, 800), samples=32):
    """A picture of the scene in the axes we sculpt in (y up)."""
    s = bpy.context.scene
    if 'key' not in bpy.data.objects:
        for name, p, e, z, c in [('key', (1.2, 3.0, 1.8), 60, 0.8, (1, .97, .92)),
                                 ('fill', (-2.2, 1.9, 1.6), 22, 1.6, (.8, .9, 1)),
                                 ('back', (0.4, 2.6, -2.2), 50, 0.8, (1, 1, 1))]:
            lamp = bpy.data.lights.new(name, 'AREA')
            lamp.energy, lamp.size, lamp.color = e, z, c
            o = bpy.data.objects.new(name, lamp)
            bpy.context.collection.objects.link(o)
            o.location = p
            o.rotation_euler = (Vector((0, 1.0, 0)) - Vector(p)).to_track_quat('-Z', 'Y').to_euler()
        w = bpy.data.worlds.new('world')
        s.world = w
        w.use_nodes = True
        w.node_tree.nodes['Background'].inputs[0].default_value = (.22, .25, .3, 1)
        w.node_tree.nodes['Background'].inputs[1].default_value = 0.8
        c = bpy.data.objects.new('camera', bpy.data.cameras.new('camera'))
        bpy.context.collection.objects.link(c)
        s.camera = c
        s.view_settings.view_transform = 'AgX'
    c = s.camera
    f = (Vector(eye) - Vector(at)).normalized()
    r = Vector((0, 1, 0)).cross(f).normalized()
    u = f.cross(r)
    c.matrix_world = Matrix.Translation(eye) @ Matrix((r, u, f)).transposed().to_4x4()
    c.data.angle = math.radians(fov)
    c.data.clip_start = 0.01
    s.render.resolution_x, s.render.resolution_y = size
    s.render.resolution_percentage = 100
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.render.image_settings.file_format = 'JPEG'
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)


# --- files between the stages -----------------------------------------------

def build_path(name):
    os.makedirs(BUILD, exist_ok=True)
    return os.path.join(BUILD, name + '.npz')


def save(name, v, f, **extra):
    if not isinstance(f, np.ndarray):
        f = np.array([q if len(q) == 4 else [*q, -1] for q in f], np.int32)
    np.savez(build_path(name), v=np.asarray(v, np.float32), f=f, **extra)


def load(name):
    """(vertices, faces, everything that was saved)."""
    d = np.load(build_path(name))
    f = d['f']
    faces = [[i for i in q if i >= 0] for q in f.tolist()]
    return d['v'].astype(float), faces, d
