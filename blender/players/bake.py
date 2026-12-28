# SPDX-License-Identifier: GPL-2.0-or-later
"""From sculpted detail to what a game can draw: fewer triangles, an unwrapped
surface, and pictures that carry the lost detail."""
import os

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

from scene import evaluated, face_centres, paint, positions


def tree(v, f):
    return BVHTree.FromPolygons([tuple(p) for p in v], [list(p) for p in f])


def reduce(o, triangles, keep=None):
    """Fewer triangles. `keep` gives for each vertex, from 0 to 1, how much
    of its surroundings is to survive."""
    count = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if count > triangles:
        m = o.modifiers.new('d', 'DECIMATE')
        m.ratio = triangles / count
        if keep is not None:
            g = o.vertex_groups.new(name='keep')
            for i, k in enumerate(keep(positions(o))):
                if k > 0:
                    g.add([i], float(min(k, 1)), 'REPLACE')
            m.vertex_group = 'keep'
            m.vertex_group_factor = 4
            m.invert_vertex_group = True
        evaluated(o)
    b = bmesh.new()
    b.from_mesh(o.data)
    bmesh.ops.triangulate(b, faces=b.faces)
    bmesh.ops.dissolve_degenerate(b, edges=b.edges, dist=1e-5)
    bmesh.ops.triangulate(b, faces=b.faces)
    _drop_loose(b)
    b.to_mesh(o.data)
    b.free()
    o.data.shade_smooth()
    return o


def _drop_loose(b):
    """Removes triangles that hang on nothing but a corner, or stick
    out from an edge that already has two."""
    for _ in range(3):
        loose = [q for q in b.faces if not any(e.is_manifold for e in q.edges)]
        bmesh.ops.delete(b, geom=loose, context='FACES')


def unfold(o, v, f, spare=None):
    """Mends triangles that folded over while they were reduced, by comparing
    them with the surface (v, f) they came from."""
    t = tree(v, f)
    b = bmesh.new()
    b.from_mesh(o.data)
    skip = spare or (lambda p: False)
    for _ in range(12):
        b.normal_update()
        bad = []
        for q in b.faces:
            c = q.calc_center_median()
            if not skip(c) and q.normal.dot(t.find_nearest(c)[1]) < .5:
                bad.append(q)
        edges, taken = [], set()
        for q in bad:
            e = min(q.edges, key=lambda e: e.calc_length() + 9 * e.is_boundary)
            if not e.is_boundary and not taken & set(e.verts):
                edges.append(e)
                taken |= {w for x in e.verts for y in x.link_edges for w in y.verts}
        if not edges:
            break
        bmesh.ops.collapse(b, edges=edges)
        bmesh.ops.dissolve_degenerate(b, edges=b.edges, dist=1e-6)
        bmesh.ops.triangulate(b, faces=b.faces)
    _drop_loose(b)
    b.to_mesh(o.data)
    b.free()
    o.data.shade_smooth()
    return o


def carry(o, v, f, values):
    """Reads values that belong to the vertices of (v, f) at the vertices of
    an object that lies on that surface."""
    t = tree(v, f)
    out = []
    for p in positions(o):
        c, _, i, _ = t.find_nearest(p)
        w = poly_3d_calc([Vector(v[k]) for k in f[i]], c)
        out.append(sum(values[k] * a for k, a in zip(f[i], w)))
    return np.array(out)


# --- unwrapping ----------------------------------------------------------------

def select(objects):
    for q in bpy.context.selected_objects:
        q.select_set(False)
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]


def _calm(o, label):
    """Gives a face the number most of its neighbours have, so that cuts run
    straight and no crumbs are left between them."""
    m = o.data
    label = np.asarray(label).astype(int)
    edges = {}
    for p in m.polygons:
        for e in p.edge_keys:
            edges.setdefault(e, []).append(p.index)
    near = [[] for _ in m.polygons]
    for two in edges.values():
        if len(two) == 2:
            near[two[0]].append(two[1])
            near[two[1]].append(two[0])

    def common(numbers):
        values, count = np.unique(numbers, return_counts=True)
        return values[count.argmax()], count.max()

    for _ in range(6):
        new = label.copy()
        for i, n in enumerate(near):
            if n:
                value, count = common(label[n])
                if count >= 2 and value != label[i]:
                    new[i] = value
        label = new
    for _ in range(4):
        seen = np.zeros(len(label), bool)
        for i in range(len(label)):
            if seen[i]:
                continue
            piece, todo, around = [], [i], []
            seen[i] = True
            while todo:
                j = todo.pop()
                piece.append(j)
                for n in near[j]:
                    if label[n] != label[i]:
                        around.append(label[n])
                    elif not seen[n]:
                        seen[n] = True
                        todo.append(n)
            if len(piece) < 14 and around:
                label[piece] = common(around)[0]
    return label


def unwrap(o, region=None, up=None):
    """Lays the surface flat. Faces for which `region(centres, normals)` gives
    different numbers are cut apart; without it Blender decides where to cut.
    `up(vertices)` names what should point up in the picture."""
    m = o.data
    if not m.uv_layers:
        m.uv_layers.new(name='uv')
    if region:
        k = _calm(o, region(*face_centres(o)))
        b = bmesh.new()
        b.from_mesh(m)
        b.faces.ensure_lookup_table()
        for e in b.edges:
            two = e.link_faces
            e.seam = len(two) == 2 and bool(k[two[0].index] != k[two[1].index])
        b.to_mesh(m)
        b.free()
    select([o])
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    if region:
        bpy.ops.uv.unwrap(method='ANGLE_BASED', margin=0.004)
    else:
        bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.004)
    bpy.ops.object.mode_set(mode='OBJECT')
    _flatten_crumbs(o)
    if up is not None:
        _upright(o, up(positions(o)))


def _islands(o):
    """Which piece of the unwrapped surface each corner belongs to."""
    m = o.data
    uv, corner = loops(o)
    keys = {}
    parent = list(range(len(m.polygons)))

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for p in m.polygons:
        for l in p.loop_indices:
            key = (corner[l], round(uv[l, 0], 5), round(uv[l, 1], 5))
            if key in keys:
                parent[root(p.index)] = root(keys[key])
            else:
                keys[key] = p.index
    out = np.empty(len(corner), int)
    for p in m.polygons:
        for l in p.loop_indices:
            out[l] = root(p.index)
    return out


def _flatten_crumbs(o):
    """Lays out single triangles by themselves: Blender stretches them."""
    uv, corner = loops(o)
    island = _islands(o)
    p = positions(o)[corner]
    number, count = np.unique(island, return_counts=True)
    for k in number[count <= 9]:
        for i in np.nonzero(island[::3] == k)[0] * 3:
            a, b, c = p[i:i + 3]
            x = (b - a) / (np.linalg.norm(b - a) + 1e-12)
            along = (c - a) @ x
            uv[i:i + 3] = [[0, 0], [np.linalg.norm(b - a), 0],
                           [along, np.linalg.norm(c - a - along * x)]]
    o.data.uv_layers[0].data.foreach_set('uv', uv.ravel())


def _upright(o, height):
    uv, corner = loops(o)
    island = _islands(o)
    for k in np.unique(island):
        m = island == k
        a = uv[m] - uv[m].mean(0)
        h = height[corner[m]]
        slope = np.linalg.lstsq(a, h - h.mean(), rcond=None)[0]
        slope /= np.linalg.norm(slope) + 1e-12
        c, s = slope[1], slope[0]
        uv[m] = a @ np.array([[c, -s], [s, c]]).T + uv[m].mean(0)
    o.data.uv_layers[0].data.foreach_set('uv', uv.ravel())


def loops(o):
    """(uv, vertex) of every corner of every face."""
    m = o.data
    uv = np.empty(len(m.loops) * 2)
    m.uv_layers[0].data.foreach_get('uv', uv)
    corner = np.empty(len(m.loops), int)
    m.loops.foreach_get('vertex_index', corner)
    return uv.reshape(-1, 2), corner


def pack(objects, scale, rotate='ANY', margin=0.003):
    """Puts everything into one picture. `scale` gives an object more or less
    room than its size asks for, or is a function that says so for the middle
    of a piece."""
    select(objects)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode='OBJECT')
    for o in objects:
        uv, corner = loops(o)
        much = scale.get(o.name, 1)
        if callable(much):
            island, p = _islands(o), positions(o)[corner]
            for k in np.unique(island):
                uv[island == k] *= much(p[island == k].mean(0))
        else:
            uv *= much
        o.data.uv_layers[0].data.foreach_set('uv', uv.ravel())
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(rotate=True, rotate_method=rotate, scale=True,
                            margin_method='FRACTION', margin=margin)
    bpy.ops.object.mode_set(mode='OBJECT')


# --- pictures --------------------------------------------------------------------

def image(name, size, colour, exact=False):
    i = bpy.data.images.new(name, size, size, float_buffer=exact)
    i.colorspace_settings.name = 'Non-Color'
    a = np.empty((size * size, 4), np.float32)
    a[:] = colour
    i.pixels.foreach_set(a.ravel())
    return i


def pixels(i):
    a = np.empty(i.size[0] * i.size[1] * 4, np.float32)
    i.pixels.foreach_get(a)
    return a.reshape(i.size[1], i.size[0], 4)


def bake(kind, picture, low, high, reach, samples=1, **more):
    """Bakes from detailed objects onto a simple one."""
    s = bpy.context.scene
    s.cycles.samples = samples
    s.render.bake.margin = 8
    s.render.bake.margin_type = 'EXTEND' if kind != 'EMIT' else 'ADJACENT_FACES'
    if not low.data.materials:
        paint(low, (.5, .5, .5))
    m = low.data.materials[0]
    n = m.node_tree.nodes.get('target') or m.node_tree.nodes.new('ShaderNodeTexImage')
    n.name = 'target'
    n.image = picture
    m.node_tree.nodes.active = n
    select([low] + high)
    bpy.context.view_layer.objects.active = low
    bpy.ops.object.bake(type=kind, use_selected_to_active=True, cage_extrusion=reach,
                        max_ray_distance=reach * 2.2, use_clear=False, **more)


def shape_maps(pairs, size, reach, samples=48, extra=None):
    """Normals and the shade of nearby things for (simple, detailed) pairs, as
    two arrays."""
    normal = image('normal', size, (.5, .5, 1, 1))
    shade = image('shade', size, (1, 1, 1, 1))
    for low, high in pairs:
        low.hide_render = True
        # The simple mesh lies on the detailed one: it must not shade it.
        t = paint(low, (.5, .5, .5)).node_tree
        clear = t.nodes.new('ShaderNodeBsdfTransparent')
        t.links.new(clear.outputs[0], t.nodes['Material Output'].inputs[0])
    for low, high in pairs:
        low.hide_render = False
        more = (extra or {}).get(low.name, [])
        bake('NORMAL', normal, low, high + more, reach[low.name], 4, normal_space='TANGENT')
        bake('AO', shade, low, high, reach[low.name], samples)
        low.hide_render = True
    return pixels(normal), pixels(shade)


def raster(o, size, values):
    """Draws values that belong to the vertices into the unwrapped picture.
    Returns (picture, which pixels are covered)."""
    uv, corner = loops(o)
    out = np.zeros((size, size, values.shape[1]), np.float32)
    covered = np.zeros((size, size), bool)
    p = uv * size - .5
    tri = np.arange(len(corner)).reshape(-1, 3)
    for t in tri:
        a, b, c = p[t]
        lo = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1, 0)
        hi = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 2, size)
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-9 or (hi <= lo).any():
            continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        v = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
        w = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
        u = 1 - v - w
        slack = -1.1 / max(np.sqrt(abs(area)), 1)
        m = (u >= slack) & (v >= slack) & (w >= slack)
        inside = (u >= 0) & (v >= 0) & (w >= 0)
        there = covered[y[m], x[m]] & ~inside[m]
        yy, xx = y[m][~there], x[m][~there]
        k = np.stack([u[m], v[m], w[m]], 1)[~there]
        out[yy, xx] = k @ values[corner[t]]
        covered[yy, xx] = True
    return out, covered


def spread(a, covered, rounds=8):
    """Lets the colours at the edges of the pieces run into the gaps."""
    a, c = a.copy(), covered.copy()
    for _ in range(rounds):
        total = np.zeros_like(a)
        count = np.zeros(c.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            m = np.roll(c, (dy, dx), (0, 1))
            total += np.roll(a, (dy, dx), (0, 1)) * m[..., None]
            count += m
        new = ~c & (count > 0)
        a[new] = total[new] / count[new][:, None]
        c |= new
    return a


def halve(a, size):
    k = a.shape[0] // size
    return a.reshape(size, k, size, k, a.shape[2]).mean((1, 3)) if k > 1 else a


def to_srgb(a):
    return np.where(a <= .0031308, a * 12.92, 1.055 * np.maximum(a, 1e-6) ** (1 / 2.4) - .055)


def write_webp(path, a, quality):
    """Writes an array (first row at the bottom, as Blender has it) as WebP."""
    h, w = a.shape[:2]
    if a.shape[2] == 1:
        a = np.repeat(a, 3, 2)
    full = np.ones((h, w, 4), np.float32)
    full[..., :a.shape[2]] = np.clip(a, 0, 1)
    i = bpy.data.images.new('out', w, h, alpha=a.shape[2] == 4)
    i.colorspace_settings.name = 'Non-Color'
    i.alpha_mode = 'CHANNEL_PACKED'
    i.pixels.foreach_set(full.ravel())
    s = bpy.context.scene
    k = s.render.image_settings
    k.file_format = 'WEBP'
    k.quality = quality
    k.color_mode = 'RGBA' if a.shape[2] == 4 else 'RGB'
    s.view_settings.view_transform = 'Raw'
    s.view_settings.look = 'None'
    i.save_render(path, scene=s)
    bpy.data.images.remove(i)
    size = os.path.getsize(path) // 1024
    print('   %s %d x %d, %d KB' % (os.path.basename(path), w, h, size), flush=True)
    return size


# --- vertices for the game ---------------------------------------------------------

def corners(o, data, at_corners=None):
    """Splits an unwrapped, triangulated object into the vertices a graphics
    card wants. `data` maps names to arrays with one row for each vertex of
    the object, `at_corners` to arrays with one for each corner of a face.
    Returns (channels, triangles)."""
    m = o.data
    n = len(m.loops)
    m.calc_tangents(uvmap=m.uv_layers[0].name)

    def read(name, width):
        a = np.empty(n * width)
        m.loops.foreach_get(name, a)
        return a.reshape(-1, width)

    normal, tangent, sign = read('normal', 3), read('tangent', 3), read('bitangent_sign', 1)
    uv, corner = loops(o)
    key = np.c_[corner, np.round(uv * 16384), np.round(normal * 60), np.round(tangent * 12),
                sign].astype(int)
    _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
    vertex = corner[first]
    out = dict(position=positions(o)[vertex], normal=normal[first],
               tangent=np.c_[tangent[first], sign[first]],
               uv=np.c_[uv[first, 0], 1 - uv[first, 1]])
    for name, a in data.items():
        out[name] = np.asarray(a)[vertex]
    for name, a in (at_corners or {}).items():
        out[name] = np.asarray(a)[first]
    return out, back.reshape(-1, 3)


def mirrored(channels, triangles):
    """The same part for the other side of the body."""
    c = {k: v.copy() for k, v in channels.items()}
    for k in ('position', 'normal', 'tangent', 'rest'):
        if k in c:
            c[k][:, 0] *= -1
    c['tangent'][:, 3] *= -1
    return c, triangles[:, ::-1]


def join(parts):
    """One mesh out of several (channels, triangles)."""
    out, tris, offset = {}, [], 0
    for c, t in parts:
        for k, v in c.items():
            out.setdefault(k, []).append(v)
        tris.append(t + offset)
        offset += len(c['position'])
    return {k: np.concatenate(v) for k, v in out.items()}, np.concatenate(tris)


def in_draw_order(channels, triangles):
    """Sorts the triangles so that neighbours follow each other, which the
    graphics card and the compression of the file both like."""
    c = channels['position'][triangles].mean(1)
    q = ((c - c.min(0)) / (np.ptp(c, axis=0).max() + 1e-9) * 1023).astype(np.int64)
    code = sum((q[:, k] >> bit & 1) << (3 * bit + k) for bit in range(10) for k in range(3))
    t = triangles[np.argsort(code, kind='stable')]
    used, first = np.unique(t.ravel(), return_index=True)
    order = used[np.argsort(first)]
    back = np.empty(len(channels['position']), int)
    back[order] = np.arange(len(order))
    return {k: v[order] for k, v in channels.items()}, back[t]


def lay_out(o, anchor=None):
    """Keeps the unwrapped surface in metres, pieces upright, as a second
    place for each corner: patterns of the cloth and the shirt number are laid
    on it. `anchor(vertices)` may give a place to line pieces up with."""
    uv, corner = loops(o)
    island = _islands(o)
    p = positions(o)[corner].reshape(-1, 3, 3)
    q = uv.reshape(-1, 3, 2)
    solid = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1)
    e, g = q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]
    flat = np.abs(e[:, 0] * g[:, 1] - e[:, 1] * g[:, 0])
    out = uv.copy()
    at = anchor(positions(o))[corner] if anchor else None
    for k in np.unique(island):
        m = island == k
        faces = m[::3]
        out[m] *= np.sqrt(solid[faces].sum() / max(flat[faces].sum(), 1e-12))
        if at is not None:
            out[m] += (at[m] - out[m]).mean(0)
    layer = o.data.uv_layers.new(name='cloth')
    layer.data.foreach_set('uv', out.ravel())
    o.data.uv_layers.active_index = 0


def cloth_places(o):
    """(places in metres, how far they are turned in the picture, from 0 to 1
    for a full turn)."""
    m = o.data
    a = np.empty(len(m.loops) * 2)
    m.uv_layers['cloth'].data.foreach_get('uv', a)
    a = a.reshape(-1, 2)
    uv, _ = loops(o)
    island = _islands(o)
    turned = np.zeros(len(uv))
    for k in np.unique(island):
        i = island == k
        x, y = a[i] - a[i].mean(0), uv[i] - uv[i].mean(0)
        angle = np.arctan2((x[:, 0] * y[:, 1] - x[:, 1] * y[:, 0]).sum(), (x * y).sum())
        turned[i] = angle / (2 * np.pi) % 1
    return a, turned
