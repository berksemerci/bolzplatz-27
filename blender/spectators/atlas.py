# SPDX-License-Identifier: GPL-2.0-or-later
"""The two pictures all spectators share: how the surface lies and how open it
is (`people_shape`), and how it is painted (`people_look`). Each body, each
head, the scarf and what is sold has a square of its own in them."""
import bpy
import numpy as np

from bake import halve, spread
from scene import mesh_object
from shell import unit_rows

## What there is only one of, on both sides of the body.
ONCE = ('torso', 'skirt', 'head', 'hat', 'scarf', 'body', 'cup', 'bun', 'tray', 'apron')
## Squares across and down, and how many pixels each is wide.
ACROSS, DOWN, CELL = 4, 4, 512
FINER = 2


def cell(n):
    """(left, bottom) of a square, from 0 to 1, counted from the top left."""
    return n % ACROSS / ACROSS, 1 - (n // ACROSS + 1) / DOWN


def shades(solids, samples=96, reach=.45):
    """Works out how open every vertex lies: mostly by itself, for what covers
    it now will move away, and a little between all the others."""
    objects = []
    for name, (solid, _) in solids.items():
        o = mesh_object(name, solid.v, solid.t)
        o.data.color_attributes.new('open', 'FLOAT_COLOR', 'POINT')
        o.data.color_attributes.active_color_index = 0
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        o.data.materials.append(m)
        objects.append((o, solid))
        if name not in ONCE:
            other = mesh_object('other', solid.v * [-1, 1, 1], solid.t[:, ::-1])
            objects.append((other, None))
    s = bpy.context.scene
    w = s.world or bpy.data.worlds.new('world')
    s.world = w
    w.light_settings.distance = reach
    s.cycles.samples = samples
    s.render.bake.target = 'VERTEX_COLORS'
    limbs = (('sleeve', 'hand'), ('leg', 'shoe'))
    for alone in (True, False):
        for o, solid in objects:
            if solid is not None:
                _bake(o, solid, objects, limbs, alone)
    s.render.bake.target = 'IMAGE_TEXTURES'
    for o, _ in objects:
        bpy.data.objects.remove(o, do_unlink=True)


def _bake(o, solid, objects, limbs, alone):
    """One pass for one object: `alone` with nothing but its own limb."""
    name = o.name.split('.')[0]
    for q, _ in objects:
        other = q.name.split('.')[0]
        q.hide_render = alone and q != o and not any(
            name in two and other in two for two in limbs) and name != 'head'
        q.select_set(False)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.bake(type='AO')
    a = np.empty(len(solid.v) * 4, np.float32)
    o.data.color_attributes[0].data.foreach_get('color', a)
    a = a.reshape(-1, 4)[:, 0].astype(float)
    solid.open = a if alone else solid.open * .7 + a * .3


def raster(shell_, size):
    """Lays a strip flat in a square of `size` pixels. Returns the pixels it
    covers as (rows, columns) from the bottom, and for each its triangle and
    the shares of the three corners."""
    uv = shell_.uv * size - .5
    taken = np.full((size, size), 9.0, np.float32)
    which = np.zeros((size, size), int)
    share = np.zeros((size, size, 3))
    for n, t in enumerate(shell_.t):
        a, b, c = uv[t]
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-6:
            continue
        lo = np.maximum(np.floor(np.min([a, b, c], 0)).astype(int) - 2, 0)
        hi = np.minimum(np.ceil(np.max([a, b, c], 0)).astype(int) + 3, size)
        x, y = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        v = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
        w = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
        k = np.stack([1 - v - w, v, w], -1)
        out = np.maximum(0, -k.min(-1)) * np.sqrt(abs(area))
        m = (out < 2.2) & (out < taken[y, x])
        taken[y[m], x[m]] = out[m]
        which[y[m], x[m]] = n
        share[y[m], x[m]] = k[m]
    rows, columns = np.nonzero(taken < 8)
    return rows, columns, which[rows, columns], share[rows, columns]


def square(shells, solids):
    """Draws one square: (shape, look), first row at the bottom."""
    size = CELL * FINER
    shape = np.zeros((size, size, 3), np.float32)
    shape[:] = [.5, .5, 1]
    look = np.zeros((size, size, 4), np.float32)
    covered = np.zeros((size, size), bool)
    for s, of in shells:
        if of is None:
            continue
        solid, paint = solids[of]
        rows, columns, tri, k = raster(s, size)
        corner = s.t[tri]

        def at(a):
            return (a[corner] * k[..., None]).sum(1)

        p, n = at(s.v), unit_rows(at(s.n))
        t = at(s.tangent)
        t = unit_rows(t)
        b = np.cross(n, t) * s.sign[corner[:, 0]][:, None]
        hit = np.zeros(len(p), int)
        where = p.copy()
        cast, near = solid.tree.ray_cast, solid.tree.find_nearest
        for i, (q, d) in enumerate(zip((p + n * .045).tolist(), (-n).tolist())):
            f = cast(q, d, .10)
            if f[0] is None:
                f = near(p[i].tolist())
            where[i], hit[i] = f[0], f[2]
        fine = unit_rows(solid.read(solid.n, hit, where))
        # What our three directions have to be mixed with to give the fine one.
        m = np.stack([t, b, n], 2)
        mixed = np.linalg.solve(m + np.eye(3) * 1e-6, fine[..., None])[..., 0]
        mixed[:, 2] = np.maximum(mixed[:, 2], .15)
        mixed = unit_rows(mixed)
        open_ = solid.read(solid.open[:, None], hit, where)[:, 0]
        if hasattr(paint, 'paint'):
            colour = paint.paint(hit, where)
        else:
            colour = paint(where, fine)
        # The picture keeps roots: more steps for what is dark.
        rgb = np.sqrt(np.clip(colour[:, :3] / 1.6, 0, 1))
        # Nothing is quite dark: what is hidden here may show when he moves.
        shape[rows, columns] = np.c_[mixed[:, :2] * .5 + .5, .32 + .68 * open_]
        look[rows, columns] = np.c_[rgb, .08 + .92 * np.clip(colour[:, 3], 0, 1)]
        covered[rows, columns] = True
    shape = spread(shape, covered, 24)
    look = spread(look, covered, 24)
    look[..., 3] = np.maximum(look[..., 3], .08)
    return halve(shape, CELL), halve(look, CELL)


def assemble(squares):
    """All squares as one picture, in the order of `cell`."""
    first = squares[0]
    out = np.zeros((DOWN * CELL, ACROSS * CELL, first.shape[2]), np.float32)
    out[...] = [.5, .5, 1] if first.shape[2] == 3 else [.6, .6, .6, 1]
    for n, a in enumerate(squares):
        x, y = cell(n)
        x, y = round(x * ACROSS * CELL), round(y * DOWN * CELL)
        out[y:y + CELL, x:x + CELL] = a
    return out
