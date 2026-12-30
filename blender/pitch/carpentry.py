# SPDX-License-Identifier: GPL-2.0-or-later
"""Timber for the goals and boards somebody nailed together: planks and beams
that are crooked, split and painted, posts, rope and nails.

Every point carries a colour that is its paint, as it is written, or one of
the codes of cage.py, and in a second UV map ("wood") how much of that paint is
left and how fresh the wood is, both from 0 to 1.
"""

import bmesh
import numpy as np
from mathutils import Vector

import cage
from shape_kit import Parts

MATERIALS = ["steel", "timber", "concrete", "planks", "rust"]
STEEL, TIMBER, CONCRETE, PLANKS, RUST = range(5)
BARE, GOAL, BOARD, ACCENT, FENCE = cage.BARE, cage.GOAL, cage.BOARD, cage.ACCENT, cage.FENCE
ROPE = (0.72, 0.62, 0.44)


class Carpenter(Parts):
    """Parts of timber. `wood` is (paint left, freshness) of what is added next."""

    def __init__(self, seed=1):
        super().__init__(seed=seed)
        self.wood = (0.0, 0.0)
        self.woods = []
        self.sawn = set()

    def _add(self, vertices, faces, uvs, smooth):
        super()._add(vertices, faces, uvs, smooth)
        self.woods += [self.wood] * len(vertices)

    def timber(self, start, end, width, thick, face, cuts=4, chamfer=0.004, bow=0.0, twist=0.0,
               waney=0.0, ragged=(0.0, 0.0), strips=1, slant=(0.0, 0.0)):
        """A board from `start` to `end`, `width` across and `thick` along `face`,
        which is the way its good side looks. It may `bow` towards that side,
        `twist` (radians from end to end), have wavy edges (`waney`, metres), and
        its ends may be `ragged` or sawn at a `slant` (metres from edge to edge)."""
        start, end, face = Vector(start), Vector(end), Vector(face)
        along = (end - start).normalized()
        length = (end - start).length
        face = (face - along * face.dot(along)).normalized()
        across = along.cross(face)
        half, deep = width / 2, thick / 2
        chamfer = min(chamfer, half * 0.6, deep * 0.6)
        inner = np.linspace(-(half - chamfer), half - chamfer, strips + 1)
        # Around the board: its good side, one edge, its back, the other edge.
        ring = [(v, deep) for v in inner] + [(half, deep - chamfer), (half, chamfer - deep)]
        ring += [(v, -deep) for v in inner[::-1]] + [(-half, chamfer - deep),
                                                     (-half, deep - chamfer)]
        count = len(ring)
        stops = np.linspace(0.0, 1.0, cuts + 1)
        wave = [self.rng.uniform(-1.0, 1.0, cuts + 1) * waney for _ in range(2)]
        jags = [self.rng.uniform(0.0, 1.0, strips + 1) * r for r in ragged]
        vertices, places = [], []
        for i, t in enumerate(stops):
            turn = twist * (t - 0.5)
            middle = start.lerp(end, t) + face * (bow * 4.0 * t * (1.0 - t))
            for v, d in ring:
                edge = wave[0][i] if v > 0 else wave[1][i]
                wide = v + edge * abs(v) / half
                a = wide * np.cos(turn) - d * np.sin(turn)
                b = wide * np.sin(turn) + d * np.cos(turn)
                s = 0.0
                for last, sign, jag, tilt in ((0, 1, jags[0], slant[0]),
                                              (cuts, -1, jags[1], slant[1])):
                    if i == last:
                        s = sign * np.interp(v, inner, jag) + tilt * v / width
                vertices.append(middle + across * a + face * b + along * s)
                places.append(t * length + s)
        faces, uvs = [], []
        round_ = [0.0]
        for k in range(count):
            p, q = np.array(ring[k]), np.array(ring[(k + 1) % count])
            round_.append(round_[-1] + np.hypot(*(q - p)))
        for i in range(cuts):
            for k in range(count):
                n = (k + 1) % count
                a, b, c, d = i * count + k, i * count + n, (i + 1) * count + n, (i + 1) * count + k
                faces.append((a, b, c, d))
                uvs.append([(places[a], round_[k]), (places[b], round_[k + 1]),
                            (places[c], round_[k + 1]), (places[d], round_[k])])
        # The ends, in strips from the good side to the back.
        back = 2 * strips + 3
        for i, flip in ((0, True), (cuts, False)):
            loop = i * count
            quads = [(k, k + 1, back - k - 1, back - k) for k in range(strips)]
            quads += [(strips, strips + 1, strips + 2, strips + 3), (back, back + 1, back + 2, 0)]
            for quad in quads:
                corners = [loop + k for k in (quad[::-1] if flip else quad)]
                faces.append(corners)
                # End grain is short and dark: a thin slice of the texture.
                uvs.append([(ring[c - loop][1] * 0.3, ring[c - loop][0]) for c in corners])
        first = len(self.faces)
        self._add(vertices, faces, uvs, True)
        self.sawn.update(range(first, len(self.faces)))

    def pole(self, points, radius, sides=9, rough=0.12, seed=None):
        """A post that was split or left round: every edge has its own thickness."""
        points = [Vector(p) for p in points]
        first = len(self.vertices)
        self.tube(points, radius, sides, True)
        own = 1.0 + self.rng.uniform(-rough, rough, sides)
        for i, p in enumerate(points):
            drift = 1.0 + self.rng.uniform(-rough, rough, sides) * 0.35
            for k in range(sides):
                at = first + i * sides + k
                self.vertices[at] = p + (self.vertices[at] - p) * float(own[k] * drift[k])

    def nail(self, at, way, size=0.006):
        """The head of a nail. Nobody sees its sides."""
        slot, colour = self.slot, self.colour
        self.slot, self.colour = STEEL, BARE
        at, way = Vector(at), Vector(way).normalized()
        side = way.orthogonal().normalized()
        up = way.cross(side)
        head = [at + way * 0.0025 + (side * np.cos(a) + up * np.sin(a)) * size
                for a in np.arange(6) * np.pi / 3]
        self._add(head, [range(6)], [[(p.x, p.z) for p in head]], False)
        self.slot, self.colour = slot, colour

    def screw(self, at, way, size=0.011):
        """A hexagonal head, seen from too far away to need its washer."""
        at, way = Vector(at), Vector(way).normalized()
        self.tube([at - way * 0.002, at + way * size * 0.8], [size * 1.08, size * 0.92], 6)

    def rope(self, points, radius, sides=6, turns_per_metre=26.0):
        """A laid rope: its strands run around it."""
        points = [Vector(p) for p in points]
        first = len(self.vertices)
        self.tube(points, radius, sides, True)
        for i, p in enumerate(points):
            for k in range(sides):
                at = first + i * sides + k
                thick = 1.12 if (k + i) % 2 == 0 else 0.86
                self.vertices[at] = p + (self.vertices[at] - p) * thick

    def lashing(self, centre, axis, radii, turns=4, radius=0.007, spread=0.018, lean=0.0, sides=5,
                steps=12):
        """Rope or wire wound around a joint: an oval of `radii` (two ways across
        `axis`), its turns `spread` apart."""
        centre, axis = Vector(centre), Vector(axis).normalized()
        side = Vector((1, 0, 0)) if abs(axis.x) < 0.7 else Vector((0, 1, 0))
        side = (side - axis * side.dot(axis)).normalized()
        up = axis.cross(side)
        points = []
        total = turns * steps
        for i in range(total + 1):
            a = 2 * np.pi * i / steps
            rise = (i / total - 0.5) * spread * turns
            out = 1.0 + self.rng.uniform(-0.02, 0.05)
            points.append(centre + axis * (rise + lean * np.cos(a))
                          + side * (np.cos(a) * radii[0] * out) + up * (np.sin(a) * radii[1] * out))
        self.rope(points, radius, sides)

    def _sharpen(self, mesh, angle=np.radians(28.0)):
        """Sawn timber is smooth along its length and has sharp edges."""
        shape = bmesh.new()
        shape.from_mesh(mesh)
        shape.faces.ensure_lookup_table()
        for edge in shape.edges:
            if len(edge.link_faces) == 2 and edge.link_faces[0].index in self.sawn:
                edge.smooth = bool(edge.calc_face_angle(0.0) < angle)
        shape.to_mesh(mesh)
        shape.free()

    def build(self, name, materials=MATERIALS):
        thing = super().build(name, materials)
        mesh = thing.data
        self._sharpen(mesh)
        if materials is not MATERIALS or TIMBER not in self.slots:
            return thing
        layer = mesh.uv_layers.new(name="wood")
        corners = np.empty(len(mesh.loops), int)
        mesh.loops.foreach_get("vertex_index", corners)
        # A glb counts y from the other end, so what arrives is how weathered it is.
        layer.data.foreach_set("uv", np.array(self.woods, np.float32)[corners].ravel())
        mesh.uv_layers.active_index = 0
        return thing
