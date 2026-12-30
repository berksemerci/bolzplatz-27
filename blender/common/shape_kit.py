# SPDX-License-Identifier: GPL-2.0-or-later
"""Hard things out of simple parts: tubes, bevelled boxes, bolts, welds. All
parts of one thing are gathered in a `Parts`, which gives every corner its
place on the texture in metres and every point a colour.
"""

import bpy
import numpy as np
from mathutils import Matrix, Vector

import scene_kit as scene


class Parts:
    """Collects parts; `build` makes one object of them."""

    def __init__(self, texture_metres=2.0, seed=1):
        self.vertices, self.faces, self.uvs = [], [], []
        self.colours, self.slots, self.smooth = [], [], []
        self.scale = 1.0 / texture_metres
        self.rng = np.random.default_rng(seed)
        self.slot = 0
        self.colour = (1.0, 1.0, 1.0)

    def _add(self, vertices, faces, uvs, smooth):
        """`uvs` are in metres, one list per face."""
        start = len(self.vertices)
        shift = self.rng.random(2)
        self.vertices += [Vector(v) for v in vertices]
        self.colours += [self.colour] * len(vertices)
        for face, uv in zip(faces, uvs):
            self.faces.append([start + i for i in face])
            self.uvs.append([(u * self.scale + shift[0], v * self.scale + shift[1])
                             for u, v in uv])
            self.slots.append(self.slot)
            self.smooth.append(smooth)

    def tube(self, points, radius, sides=12, caps=True, rings=None):
        """A round bar along `points`; `radius` may be one for each point."""
        points = [Vector(p) for p in points]
        radii = radius if isinstance(radius, (list, tuple)) else [radius] * len(points)
        ways = []
        for i in range(len(points)):
            a, b = points[max(i - 1, 0)], points[min(i + 1, len(points) - 1)]
            ways.append((b - a).normalized())
        side = ways[0].orthogonal().normalized()
        vertices, along = [], [0.0]
        for i, p in enumerate(points):
            if i:
                along.append(along[-1] + (p - points[i - 1]).length)
                side = (side - ways[i] * side.dot(ways[i])).normalized()
            up = ways[i].cross(side)
            for k in range(sides):
                a = 2 * np.pi * k / sides
                vertices.append(p + (side * np.cos(a) + up * np.sin(a)) * radii[i])
        faces, uvs = [], []
        round_ = 2 * np.pi * max(radii)
        for i in range(len(points) - 1):
            for k in range(sides):
                n = (k + 1) % sides
                faces.append((i * sides + k, i * sides + n, (i + 1) * sides + n, (i + 1) * sides + k))
                v0, v1 = k / sides * round_, (k + 1) / sides * round_
                uvs.append([(along[i], v0), (along[i], v1), (along[i + 1], v1), (along[i + 1], v0)])
        if caps:
            for ring, flip in ((0, True), (len(points) - 1, False)):
                loop = [ring * sides + k for k in range(sides)]
                faces.append(loop[::-1] if flip else loop)
                uvs.append([(np.cos(2 * np.pi * k / sides) * radii[ring],
                             np.sin(2 * np.pi * k / sides) * radii[ring]) for k in range(sides)])
        self._add(vertices, faces, uvs, True)

    def ball(self, centre, radius, sides=12, rings=8, squash=(1, 1, 1)):
        vertices, faces, uvs = [], [], []
        for j in range(rings + 1):
            a = np.pi * j / rings
            for k in range(sides):
                b = 2 * np.pi * k / sides
                vertices.append(Vector(centre) + Vector((np.sin(a) * np.cos(b) * squash[0],
                                np.sin(a) * np.sin(b) * squash[1], np.cos(a) * squash[2])) * radius)
        for j in range(rings):
            for k in range(sides):
                n = (k + 1) % sides
                faces.append((j * sides + k, (j + 1) * sides + k, (j + 1) * sides + n, j * sides + n))
                uvs.append([(p * radius * 0.6, q * radius * 0.4) for p, q in
                            ((k, j), (k, j + 1), (k + 1, j + 1), (k + 1, j))])
        self._add(vertices, faces, uvs, True)

    def box(self, low, high, bevel=0.004, cuts=1, turn=None, grain=0):
        """A box with chamfered edges. It is divided into `cuts` along its
        longest side; `grain` is the axis the texture's x runs along."""
        low, high = np.array(low, float), np.array(high, float)
        middle, half = (low + high) / 2, (high - low) / 2
        bevel = min(bevel, half.min() * 0.9)
        long_axis = int(np.argmax(half))
        lists = []
        for axis in range(3):
            inner = half[axis] - bevel
            stops = np.linspace(-inner, inner, (cuts if axis == long_axis else 1) + 1)
            lists.append(stops)
        index, vertices, faces, uvs = {}, [], [], []

        def point(p):
            key = tuple(np.round(p, 6))
            if key not in index:
                index[key] = len(vertices)
                vertices.append(p)
            return index[key]

        def add(corners, normal):
            corners = [np.array(c) for c in corners]
            turning = np.cross(corners[1] - corners[0], corners[2] - corners[0])
            if turning @ normal < 0:
                corners = corners[::-1]
            faces.append([point(c) for c in corners])
            strong = int(np.argmax(np.abs(normal)))
            axes = [i for i in range(3) if i != strong]
            if grain in axes:
                axes = [grain] + [i for i in axes if i != grain]
            uvs.append([(c[axes[0]], c[axes[1]] + c[strong]) for c in corners])

        for axis in range(3):
            a, b = [i for i in range(3) if i != axis]
            for sign in (-1.0, 1.0):
                normal = np.zeros(3)
                normal[axis] = sign
                for i in range(len(lists[a]) - 1):
                    for j in range(len(lists[b]) - 1):
                        corners = []
                        for u, v in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                            c = np.zeros(3)
                            c[axis], c[a], c[b] = sign * half[axis], lists[a][u], lists[b][v]
                            corners.append(c)
                        add(corners, normal)
            # The chamfers along this axis.
            for sa in (-1.0, 1.0):
                for sb in (-1.0, 1.0):
                    normal = np.zeros(3)
                    normal[a], normal[b] = sa, sb
                    for i in range(len(lists[axis]) - 1):
                        corners = []
                        for t, first in ((i, True), (i + 1, True), (i + 1, False), (i, False)):
                            c = np.zeros(3)
                            c[axis] = lists[axis][t]
                            c[a] = sa * (half[a] if first else half[a] - bevel)
                            c[b] = sb * (half[b] - bevel if first else half[b])
                            corners.append(c)
                        add(corners, normal)
        for sx in (-1.0, 1.0):
            for sy in (-1.0, 1.0):
                for sz in (-1.0, 1.0):
                    s = np.array([sx, sy, sz])
                    inner = half - bevel
                    corners = []
                    for axis in range(3):
                        c = inner.copy()
                        c[axis] = half[axis]
                        corners.append(c * s)
                    add(corners, s)
        spin = Matrix(turn).to_3x3() if turn is not None else Matrix.Identity(3)
        self._add([spin @ Vector(v) + Vector(middle) for v in vertices], faces, uvs, False)

    def bolt(self, at, way, size=0.012):
        """A hexagonal head on a washer, looking along `way`."""
        at, way = Vector(at), Vector(way).normalized()
        self.tube([at, at + way * size * 0.25], size * 1.35, 10)
        self.tube([at + way * size * 0.25, at + way * size * 0.95], size * 0.85, 6)

    def weld(self, centre, way, radius, bead=0.006, sides=16):
        """A bead of weld around a bar of `radius` that runs along `way`."""
        way = Vector(way).normalized()
        side = way.orthogonal().normalized()
        up = way.cross(side)
        points = []
        for k in range(sides + 1):
            a = 2 * np.pi * k / sides
            points.append(Vector(centre) + (side * np.cos(a) + up * np.sin(a)) * radius)
        radii = [bead * self.rng.uniform(0.75, 1.1) for _ in points]
        radii[-1] = radii[0]
        self.tube(points, radii, 5, False)

    def build(self, name, materials):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices, [], self.faces)
        layer = mesh.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", np.array([c for uv in self.uvs for c in uv]).ravel())
        for material in materials:
            mesh.materials.append(bpy.data.materials.get(material)
                                  or bpy.data.materials.new(material))
        mesh.polygons.foreach_set("material_index", self.slots)
        mesh.polygons.foreach_set("use_smooth", self.smooth)
        mesh.update()
        scene.set_point_colours(mesh, "paint", np.array(self.colours, np.float32))
        thing = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        return thing


def shade_points(thing, around=(), distance=0.6, samples=96, strength=1.0):
    """Works out how much of the sky each point of `thing` sees, with the
    objects `around` in the way, and keeps it in the alpha of its colours."""
    mesh = thing.data
    layer = mesh.color_attributes.new("sky", "FLOAT_COLOR", "POINT")
    mesh.color_attributes.active_color = layer
    world = bpy.context.scene.world or bpy.data.worlds.new("World")
    bpy.context.scene.world = world
    world.light_settings.distance = distance
    bpy.context.scene.cycles.samples = samples
    scene.activate(thing)
    bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
    sky = np.empty(len(mesh.vertices) * 4, np.float32)
    mesh.color_attributes["sky"].data.foreach_get("color", sky)
    paint = np.empty(len(mesh.vertices) * 4, np.float32)
    mesh.color_attributes["paint"].data.foreach_get("color", paint)
    paint = paint.reshape(-1, 4)
    paint[:, 3] = 1.0 - (1.0 - np.clip(sky.reshape(-1, 4)[:, 0], 0, 1)) * strength
    mesh.color_attributes["paint"].data.foreach_set("color", paint.ravel())
    mesh.color_attributes.remove(mesh.color_attributes["sky"])
    mesh.color_attributes.active_color = mesh.color_attributes["paint"]
