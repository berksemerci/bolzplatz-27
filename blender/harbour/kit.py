# SPDX-License-Identifier: GPL-2.0-or-later
"""The tool box the harbour is made with. Imported by the other scripts.

A Kit collects shapes: boxes with worn edges, turned things, ropes, hulls. It
is written to in the axes of the game (x along the pitch, y up, z towards the
camera, in metres) and turned into one Blender mesh at the end.

Every face carries
- UVMap: where it lies on its material, in tiles;
- Light: where it lies on the light map, or a small square of the picture its
  own light is baked in (see bake.py);
- Look, a colour: RGB the paint as the root of its light, A the material and
  who decides on the paint: (material + 16 * PAINTS index) / 255. The two sets
  of materials are in textures.py; a mesh uses one of them.
"""
import math
from contextlib import contextmanager

import bmesh
import bpy
import numpy as np

import textures

LAYERS = {}
for _set in (textures.GROUND, textures.THINGS):
    for _i, (_name, _metres) in enumerate(_set):
        LAYERS[_name] = (_i, _metres)

## Who decides on the paint of a face, in the order the shader knows them:
## nobody but the model, the paint of the ground, the colours of its houses,
## three paints drawn for boats and cargo, the paint of one copy of a thing;
## then glass that stays dark, glass that is lit at night, and lamps.
PAINTS = ["own", "accent", "wall", "wall_2", "first", "second", "third", "copy",
          "glass", "lit", "lamp"]


def turn_matrix(x=0.0, y=0.0, z=0.0):
    """A turn around the axes, in degrees: first z, then x, then y."""
    m = np.eye(4)
    for angle, a, b in ((z, 0, 1), (x, 1, 2), (y, 2, 0)):
        if angle:
            r = np.eye(4)
            s, c = math.sin(math.radians(angle)), math.cos(math.radians(angle))
            r[a, a] = c
            r[b, b] = c
            r[b, a] = s
            r[a, b] = -s
            m = r @ m
    return m


def unit(v):
    v = np.asarray(v, dtype=float)
    long = np.linalg.norm(v)
    return v / long if long > 1e-9 else v


class Kit:
    def __init__(self, name, density=0.0, seed=1):
        self.name = name
        self.rng = np.random.default_rng(seed)
        ## Pixels of the light map for a metre. 0 bakes one light a corner.
        self.density = density
        self.matrix = np.eye(4)
        self.layer = 0
        self.metres = 1.0
        self.paint = (1.0, 1.0, 1.0)
        self.by = 0
        self._points = []
        self._count = 0
        self._loops = []
        self._sizes = []
        self._uv = []
        self._light = []
        self._look = []
        self._chart = []
        ## True for what is far away: no worn edges, fewer sides.
        self.coarse = False
        ## (width, height, density) in metres of every chart of the light map.
        self.charts = []
        # The share of windows that stay dark at night.
        self.asleep = 0.0

    # --- where and with what --------------------------------------------------

    @contextmanager
    def at(self, x=0.0, y=0.0, z=0.0, turn=0.0, tilt=0.0, roll=0.0, scale=1.0):
        """Moves everything inside. `turn` is around the upright axis, `tilt`
        around x, `roll` around z, in degrees."""
        before = self.matrix
        m = turn_matrix(tilt, turn, roll)
        s = np.ones(3) * scale
        m[:3, :3] = m[:3, :3] * s[None, :]
        m[:3, 3] = (x, y, z)
        self.matrix = before @ m
        yield self
        self.matrix = before

    @contextmanager
    def light(self, density):
        before = self.density
        self.density = density
        yield self
        self.density = before

    def use(self, layer, paint=(1.0, 1.0, 1.0), by="own", size=1.0):
        """Takes a material; `paint` as seen on a screen, `size` stretches its
        pattern."""
        self.layer, metres = LAYERS[layer]
        self.metres = metres * size
        self.paint = tuple(textures.c(*paint))
        self.by = PAINTS.index(by)
        return self

    def shade(self, amount=0.08):
        """The same paint a little lighter or darker, by chance."""
        k = 1.0 + self.rng.uniform(-amount, amount)
        self.paint = tuple(min(p * k, 1.0) for p in self.paint)
        return self

    def between(self, low, high):
        return float(self.rng.uniform(low, high))

    # --- raw shapes -------------------------------------------------------------

    def add(self, points, faces, uv, light=None, charts=None, sizes=None):
        """`faces`: corner indices of each face, counter-clockwise from outside;
        `uv` in metres for every corner in turn; `light`: the same for the light
        map, `charts` the chart of every face and `sizes` how large each is."""
        points = np.asarray(points, dtype=float)
        world = points @ self.matrix[:3, :3].T + self.matrix[:3, 3]
        mirrored = np.linalg.det(self.matrix[:3, :3]) < 0.0
        uv = np.asarray(uv, dtype=float) / self.metres
        loops = [i for f in faces for i in f]
        count = [len(f) for f in faces]
        if light is None or self.density <= 0.0:
            light = np.zeros_like(uv)
            chart = np.full(len(faces), -1)
        else:
            chart = np.asarray(charts) + len(self.charts)
            grow = np.cbrt(abs(np.linalg.det(self.matrix[:3, :3])))
            self.charts.extend((w, h, self.density * grow) for w, h in sizes)
        light = np.asarray(light, dtype=float)
        if mirrored:
            order = []
            at = 0
            for size in count:
                order.extend(range(at + size - 1, at - 1, -1))
                at += size
            loops = [loops[i] for i in order]
            uv = uv[order]
            light = light[order]
        self._points.append(world)
        self._loops.append(np.asarray(loops) + self._count)
        self._sizes.append(np.asarray(count))
        self._uv.append(uv)
        self._light.append(light)
        self._chart.append(np.asarray(chart))
        look = np.array([math.sqrt(max(p, 0.0)) for p in self.paint]
                        + [(self.layer + 16 * self.by) / 255.0])
        self._look.append(np.repeat(look[None, :], len(faces), 0))
        self._count += len(points)

    def faceted(self, points, faces, grain=0, slip=True):
        """Any closed shape with flat faces: each is laid on its material by the
        axis it looks along, the grain running along `grain` (0, 1 or 2)."""
        points = np.asarray(points, dtype=float)
        move = self.rng.uniform(0.0, 7.0, 2) if slip else np.zeros(2)
        normals = []
        for f in faces:
            p = points[list(f)]
            nrm = np.zeros(3)
            for i in range(len(f)):
                nrm += np.cross(p[i], p[(i + 1) % len(f)])
            normals.append(nrm)
        areas = np.linalg.norm(normals, axis=1)
        largest = {}
        uv, light, charts, sizes = [], [], [], []
        # Flat faces of some size get a chart each; the worn edges between
        # them share the chart of the face they look most alike.
        main = []
        for i, f in enumerate(faces):
            d = unit(normals[i])
            if areas[i] > 0.2 * areas.max() or max(abs(d)) > 0.995:
                main.append(i)
        if not main:
            main = [int(np.argmax(areas))]
        frames = []
        for i in main:
            d = unit(normals[i])
            frames.append(self._frame(d, grain))
        for i, f in enumerate(faces):
            d = unit(normals[i])
            best = max(range(len(main)), key=lambda k: float(d @ unit(normals[main[k]])))
            right, up = frames[best]
            p = points[list(f)]
            at = np.stack([p @ right, p @ up], -1)
            uv.append(at + move)
            light.append(at)
            charts.append(best)
        uv = np.concatenate(uv)
        light = np.concatenate(light)
        owner = np.repeat(charts, [len(f) for f in faces])
        for k in range(len(main)):
            mine = owner == k
            if not mine.any():
                sizes.append((0.01, 0.01))
                continue
            low = light[mine].min(0)
            light[mine] -= low
            high = light[mine].max(0)
            sizes.append((max(high[0], 0.01), max(high[1], 0.01)))
        self.add(points, faces, uv, light, charts, sizes)

    @staticmethod
    def _frame(d, grain):
        """Two directions in the plane that looks along d: the grain first."""
        along = np.zeros(3)
        along[grain] = 1.0
        if abs(d[grain]) > 0.8:
            along = np.zeros(3)
            along[(grain + 1) % 3 if grain != 0 else 2] = 1.0
        right = unit(along - d * (along @ d))
        up = np.cross(d, right)
        # Upright faces keep their patterns upright.
        if up[1] < -0.01 or (abs(up[1]) <= 0.01 and up.sum() < 0.0):
            right, up = -right, -up
        return right, up

    # --- shapes -----------------------------------------------------------------

    def box(self, low, high, edge=0.012, grain=None, jitter=0.0):
        """A block between two corners whose edges are worn off by `edge`."""
        a = np.minimum(low, high).astype(float)
        b = np.maximum(low, high).astype(float)
        size = b - a
        if grain is None:
            grain = int(np.argmax(size))
        # Nobody sees the edges of a thin board worn off.
        edge = 0.0 if self.coarse or edge <= 0.006 else min(edge, size.min() * 0.3)
        middle = (a + b) * 0.5
        half = size * 0.5
        points = []
        index = {}
        for sx in (0, 1):
            for sy in (0, 1):
                for sz in (0, 1):
                    s = np.array([sx, sy, sz]) * 2.0 - 1.0
                    corner = half * s
                    if jitter:
                        corner = corner + self.rng.uniform(-jitter, jitter, 3)
                    for axis in range(3):
                        p = corner - s * edge
                        p[axis] = corner[axis]
                        index[(sx, sy, sz, axis)] = len(points)
                        points.append(p + middle)
        faces = []
        for axis in range(3):
            u, v = (axis + 1) % 3, (axis + 2) % 3
            for side in (0, 1):
                ring = []
                for du, dv in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    k = [0, 0, 0]
                    k[axis], k[u], k[v] = side, du, dv
                    ring.append(index[(*k, axis)])
                faces.append(ring if side else ring[::-1])
        if edge > 0.0:
            for axis in range(3):
                u, v = (axis + 1) % 3, (axis + 2) % 3
                for su in (0, 1):
                    for sv in (0, 1):
                        k0, k1 = [0, 0, 0], [0, 0, 0]
                        k1[axis] = 1
                        for k in (k0, k1):
                            k[u], k[v] = su, sv
                        ring = [index[(*k0, u)], index[(*k1, u)], index[(*k1, v)],
                                index[(*k0, v)]]
                        faces.append(ring if su != sv else ring[::-1])
            for sx in (0, 1):
                for sy in (0, 1):
                    for sz in (0, 1):
                        ring = [index[(sx, sy, sz, axis)] for axis in range(3)]
                        faces.append(ring if (sx + sy + sz) % 2 else ring[::-1])
        self.faceted(points, faces, grain)

    def block(self, centre, size, edge=0.012, grain=None, jitter=0.0):
        c, s = np.asarray(centre, dtype=float), np.asarray(size, dtype=float) * 0.5
        self.box(c - s, c + s, edge, grain, jitter)

    def solid(self, points, faces, edge=0.012, grain=0, steps=1):
        """Any closed shape with flat faces, its edges worn off."""
        edge = 0.0 if self.coarse else edge
        shape = bmesh.new()
        corners = [shape.verts.new(p) for p in points]
        for f in faces:
            shape.faces.new([corners[i] for i in f])
        if edge > 0.0:
            bmesh.ops.bevel(shape, geom=list(shape.edges), offset=edge, segments=steps,
                            profile=0.5, affect="EDGES", clamp_overlap=True)
        shape.verts.index_update()
        self.faceted([v.co[:] for v in shape.verts],
                     [[v.index for v in f.verts] for f in shape.faces], grain)
        shape.free()

    def prism(self, outline, low, high, edge=0.012, grain=2, steps=1):
        """An outline in x and y (counter-clockwise) drawn out along z."""
        k = len(outline)
        points = [(x, y, low) for x, y in outline] + [(x, y, high) for x, y in outline]
        faces = [list(range(k))[::-1], list(range(k, 2 * k))]
        for i in range(k):
            j = (i + 1) % k
            faces.append([i, j, j + k, i + k])
        self.solid(points, faces, edge, grain, steps)

    def beam(self, start, end, width, height=None, edge=0.01, up=(0.0, 1.0, 0.0)):
        """A squared timber or steel bar from one point to another."""
        height = height or width
        start, end = np.asarray(start, dtype=float), np.asarray(end, dtype=float)
        along = unit(end - start)
        up = np.asarray(up, dtype=float)
        if abs(along @ up) > 0.98:
            up = np.array([0.0, 0.0, 1.0])
        side = unit(np.cross(along, up))
        up = np.cross(side, along)
        before = self.matrix
        m = np.eye(4)
        m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = along, up, side, start
        self.matrix = before @ m
        long = float(np.linalg.norm(end - start))
        self.box((0.0, -height * 0.5, -width * 0.5), (long, height * 0.5, width * 0.5), edge, 0)
        self.matrix = before

    def surface(self, rows, closed_u=False, flip=False, uv_scale=(1.0, 1.0), lengths=None,
                one_chart=True):
        """A skin over rows of points: rows[i][j], j running along. It is seen
        from the side where j runs to the right and i upwards."""
        p = np.asarray(rows, dtype=float)
        ni, nj = p.shape[:2]
        wrap = nj if closed_u else nj - 1
        # Lengths along both ways, as a mean over the skin.
        du = np.linalg.norm(np.roll(p, -1, 1) - p, axis=-1)
        dv = np.linalg.norm(p[1:] - p[:-1], axis=-1)
        u = np.concatenate([[0.0], np.cumsum(du[:, :wrap].mean(0))])
        v = np.concatenate([[0.0], np.cumsum(dv.mean(1))])
        faces, uv = [], []
        same = [tuple(q) for q in np.round(p.reshape(-1, 3), 5).tolist()]
        for i in range(ni - 1):
            for j in range(wrap):
                k = (j + 1) % nj
                ring = [i * nj + j, i * nj + k, (i + 1) * nj + k, (i + 1) * nj + j]
                at = [(u[j], v[i]), (u[j + 1], v[i]), (u[j + 1], v[i + 1]), (u[j], v[i + 1])]
                if flip:
                    ring, at = ring[::-1], at[::-1]
                # A row that has shrunk to a point leaves triangles.
                corners, places = [], []
                for a, b in zip(ring, at):
                    if any(same[o] == same[a] for o in corners):
                        continue
                    corners.append(a)
                    places.append(b)
                if len(corners) >= 3:
                    faces.append(corners)
                    uv.extend(places)
        if not faces:
            return
        uv = np.asarray(uv)
        move = self.rng.uniform(0.0, 7.0, 2)
        self.add(p.reshape(-1, 3), faces, uv * np.asarray(uv_scale) + move, uv,
                 np.zeros(len(faces), dtype=int), [(max(u[-1], 0.01), max(v[-1], 0.01))])

    def turned(self, profile, sides=12, start=0.0, sweep=360.0, squash=(1.0, 1.0)):
        """A thing made on a lathe: the profile is a list of (radius, height)
        from the bottom to the top, or along its outside."""
        whole = abs(sweep - 360.0) < 1e-6
        sides = max(6, round(sides * 0.6)) if self.coarse else sides
        count = sides if whole else sides + 1
        rows = []
        for r, h in profile:
            row = []
            for j in range(count):
                a = math.radians(start + sweep * j / sides)
                row.append((math.sin(a) * r * squash[0], h, math.cos(a) * r * squash[1]))
            rows.append(row)
        self.surface(rows, closed_u=whole)

    def disc(self, radius, height, sides=12, inner=0.0, down=False):
        """A flat round lid."""
        if inner > 0.0:
            a, b = (inner, radius) if down else (radius, inner)
            self.turned([(a, height), (b, height)], sides)
            return
        sides = max(6, round(sides * 0.6)) if self.coarse else sides
        points = [(math.sin(2 * math.pi * j / sides) * radius, height,
                   math.cos(2 * math.pi * j / sides) * radius) for j in range(sides)]
        order = list(range(sides))
        uv = [(p[0], -p[2]) for p in points]
        light = [(p[0] + radius, -p[2] + radius) for p in points]
        if down:
            order, uv, light = order[::-1], uv[::-1], light[::-1]
        self.add(points, [order], uv, light, [0], [(2 * radius, 2 * radius)])

    def tube(self, path, radius, sides=6, closed=False, caps=True, wrap=None):
        """A bar, pipe or rope along a path. `radius` may be one for every
        point. `wrap`: how many metres of the pattern go round it once."""
        path = np.asarray(path, dtype=float)
        if self.coarse:
            sides = max(3, sides // 2)
            if len(path) > 8:
                path = path[::2] if closed else np.concatenate([path[:-1:2], path[-1:]])
                radius = np.mean(radius)
        # Thin lines need few sides.
        thickest = float(np.max(radius))
        if thickest < 0.02:
            sides = min(sides, 4 if thickest > 0.012 else 3)
        count = len(path)
        radii = np.broadcast_to(np.asarray(radius, dtype=float), (count,))
        if closed:
            ahead = np.roll(path, -1, 0) - np.roll(path, 1, 0)
        else:
            ahead = np.gradient(path, axis=0)
        ahead = ahead / np.maximum(np.linalg.norm(ahead, axis=1, keepdims=True), 1e-9)
        side = np.cross(ahead[0], (0.0, 1.0, 0.0))
        if np.linalg.norm(side) < 0.05:
            side = np.cross(ahead[0], (0.0, 0.0, 1.0))
        side = unit(side)
        rows = []
        for i in range(count):
            side = unit(side - ahead[i] * (side @ ahead[i]))
            other = np.cross(ahead[i], side)
            a = np.arange(sides) / sides * 2.0 * math.pi
            rows.append(path[i] + radii[i] * (np.cos(a)[:, None] * side
                                              + np.sin(a)[:, None] * other))
        if closed:
            rows.append(rows[0])
        points = np.concatenate(rows)
        steps = np.linalg.norm(np.diff(np.concatenate([path, path[:1]]) if closed else path,
                                       axis=0), axis=1)
        along = np.concatenate([[0.0], np.cumsum(steps)])
        around = wrap if wrap else 2.0 * math.pi * float(radii.mean())
        faces, uv, light = [], [], []
        for i in range(len(rows) - 1):
            for j in range(sides):
                k = (j + 1) % sides
                faces.append([i * sides + j, i * sides + k, (i + 1) * sides + k,
                              (i + 1) * sides + j])
                for a, b in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)):
                    uv.append((along[a], b / sides * around))
        light = [(b, a) for a, b in uv]
        charts = [0] * len(faces)
        sizes = [(around, max(along[-1], 0.01))]
        if caps and not closed:
            for end, order in ((0, range(sides - 1, -1, -1)), (len(rows) - 1, range(sides))):
                faces.append([end * sides + j for j in order])
                for j in order:
                    a = 2.0 * math.pi * j / sides
                    uv.append((math.cos(a) * radii[end], math.sin(a) * radii[end]))
                    light.append((min(j / sides * around, around),
                                  0.0 if end == 0 else along[-1]))
                charts.append(0)
        self.add(points, faces, np.asarray(uv) + self.rng.uniform(0, 3, 2), light, charts, sizes)

    def rope(self, path, radius=0.018, sides=5, closed=False, paint=(1.0, 1.0, 1.0)):
        self.use("rope", paint)
        # One turn of the pattern is as wide as the rope is round, and as long.
        self.metres = 2.0 * math.pi * radius
        self.tube(path, radius, sides, closed)

    # --- to Blender -------------------------------------------------------------

    def triangles(self):
        return int(sum((s - 2).sum() for s in self._sizes))

    def mesh(self, sharp=50.0):
        """Everything collected, as a Blender object in Blender's axes."""
        points = np.concatenate(self._points)
        loops = np.concatenate(self._loops)
        sizes = np.concatenate(self._sizes)
        mesh = bpy.data.meshes.new(self.name)
        mesh.vertices.add(len(points))
        mesh.vertices.foreach_set("co", np.stack(
            [points[:, 0], -points[:, 2], points[:, 1]], -1).astype(np.float32).ravel())
        mesh.loops.add(len(loops))
        mesh.loops.foreach_set("vertex_index", loops.astype(np.int32))
        mesh.polygons.add(len(sizes))
        starts = np.concatenate([[0], np.cumsum(sizes)[:-1]])
        mesh.polygons.foreach_set("loop_start", starts.astype(np.int32))
        mesh.update(calc_edges=True)
        for name, values in (("UVMap", self._uv), ("Light", self._light)):
            layer = mesh.uv_layers.new(name=name)
            layer.data.foreach_set("uv", np.concatenate(values).astype(np.float32).ravel())
        look = mesh.color_attributes.new("Look", "FLOAT_COLOR", "CORNER")
        look.data.foreach_set("color", np.repeat(np.concatenate(self._look), sizes, 0)
                              .astype(np.float32).ravel())
        chart = mesh.attributes.new("chart", "INT", "FACE")
        chart.data.foreach_set("value", np.concatenate(self._chart).astype(np.int32))
        mesh.shade_smooth()
        mesh.set_sharp_from_angle(angle=math.radians(sharp))
        thing = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        # Large faces decide which way a rounded edge looks, so that a single
        # cut reads as round.
        weigh = thing.modifiers.new("weigh", "WEIGHTED_NORMAL")
        weigh.keep_sharp = True
        weigh.weight = 80
        return thing
