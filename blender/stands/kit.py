# SPDX-License-Identifier: GPL-2.0-or-later
"""What stands, benches and kiosks are put together from: bars, boards, tubes
and sheets with few corners, whose edges are rounded by their normals.

A `Shape` collects them in the axes of Blender (x along a side, y away from
the pitch, z up). Every point carries what stands.gdshader reads:

    colour   its paint as it is written, or one of the codes below; alpha is
             how much of the sky it sees
    uv       its place on the material, in tiles of two metres, u along the
             grain; for SIGN the place on the picture of the signs
    uv2      x: (the stuff + how much paint is left) / 16, y: how old it is,
             or for CLOTH how freely it moves
"""

import json
import struct

import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

TIMBER, STEEL, ZINC, RUST, PLASTIC, SHEET, CONCRETE, CLOTH, PLATE, SIGN, LAMP, GLASS = range(12)
BARE, BOARD, ACCENT, WHITE = (0, 0, 0), (0, 1, 0), (0, 0, 1), (1, 1, 1)
TILE = 2.0


def unit(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


class Shape:
    def __init__(self, seed=1):
        self.rng = np.random.default_rng(seed)
        self.points, self.normals, self.uvs, self.colours, self.kinds = [], [], [], [], []
        self.faces = []
        self.middles = []
        self.count = 0
        self.stuff, self.paint, self.left, self.age = TIMBER, BARE, 1.0, 0.3
        self.at = np.eye(4)
        ## How much of its paint anything but timber has kept.
        self.coat = 0.8
        ## Panes of glass and the shade on the ground: points, colours, faces.
        self.veil = ([], [], [])

    def use(self, stuff, paint=BARE, left=None, age=0.3):
        self.stuff, self.paint, self.age = stuff, paint, age
        self.left = left if left is not None else 1.0 if stuff == TIMBER else self.coat
        return self

    def put(self, x=0.0, y=0.0, z=0.0, turn=0.0, lean=0.0):
        """Everything after this is moved there and turned, in degrees: around
        the upright, and before that around x."""
        m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(np.radians(turn), 4, "Z") \
            @ Matrix.Rotation(np.radians(lean), 4, "X")
        self.at = np.array(m)
        return self

    def add(self, points, normals, uvs, faces, age=None):
        points, normals = np.asarray(points, float), np.asarray(normals, float)
        n = len(points)
        self.points.append(points @ self.at[:3, :3].T + self.at[:3, 3])
        self.normals.append(normals @ self.at[:3, :3].T)
        shift = self.rng.random(2) if self.stuff != SIGN else 0.0
        scale = 1.0 / TILE if self.stuff != SIGN else 1.0
        self.uvs.append(np.asarray(uvs, float) * scale + shift)
        self.colours.append(np.tile(np.array(self.paint, float), (n, 1)))
        kind = np.empty((n, 2))
        kind[:, 0] = (self.stuff + 0.02 + 0.96 * np.clip(self.left, 0, 1)) / 16.0
        kind[:, 1] = self.age if age is None else age
        self.kinds.append(kind)
        middle = self.points[-1].mean(0)
        self.middles.append(np.tile(middle, (n, 1)))
        for face in faces:
            for k in range(1, len(face) - 1):
                self.faces.append((self.count + face[0], self.count + face[k],
                                   self.count + face[k + 1]))
        self.count += n

    # --- parts ----------------------------------------------------------------

    def beam(self, start, end, wide, thick, face=(0, 0, 1), chamfer=0.004, cuts=1, ends=True,
             bow=0.0, twist=0.0, back=True, narrow=1.0):
        """A bar from `start` to `end`: `thick` along `face`, `wide` across it.
        Without a `back` the side away from `face` is left out. `narrow` is
        what is left of its thickness at the end."""
        a, b = np.asarray(start, float), np.asarray(end, float)
        along = unit(b - a)
        length = np.linalg.norm(b - a)
        face = np.asarray(face, float)
        face = unit(face - along * (face @ along))
        across = np.cross(along, face)
        w, t = wide / 2, thick / 2
        c = min(chamfer, w * 0.7, t * 0.7)
        # Four sides, each a strip between its two chamfers.
        sides = [((-w + c, t), (w - c, t), (0, 1)), ((w, t - c), (w, -t + c), (1, 0)),
                 ((w - c, -t), (-w + c, -t), (0, -1)), ((-w, -t + c), (-w, t - c), (-1, 0))]
        round_ = [0.0, wide, wide + thick, 2 * wide + thick]
        stops = np.linspace(0, 1, cuts + 1)
        points, normals, uvs, faces = [], [], [], []

        def spot(s, p, own):
            turn = twist * (s - 0.5)
            u, v = p[0] * np.cos(turn) - p[1] * np.sin(turn), p[0] * np.sin(turn) + p[1] * np.cos(turn)
            thin = 1.0 + (narrow - 1.0) * s
            return a + along * (own + (length - 2 * own) * s if own else length * s) \
                + across * u + face * (v * thin + (thin - 1.0) * t + bow * 4 * s * (1 - s))

        inset = c if ends else 0.0
        for i, s in enumerate(stops):
            for k, (p, q, n) in enumerate(sides):
                for j, corner in enumerate((p, q)):
                    points.append(spot(s, corner, inset))
                    normals.append(across * n[0] + face * n[1])
                    uvs.append((length * s, round_[k] + (0 if j == 0 else (wide, thick)[k % 2])))
        for i in range(cuts):
            o, p = i * 8, (i + 1) * 8
            for k in range(4):
                if k != 2 or back:
                    faces.append((o + 2 * k, o + 2 * k + 1, p + 2 * k + 1, p + 2 * k))
                if c > 0 and (back or k not in (1, 2)):
                    m = 2 * k + 1
                    n = (2 * k + 2) % 8
                    faces.append((o + m, o + n, p + n, p + m))
        if ends:
            for i, way in ((0, -1), (cuts, 1)):
                ring = i * 8
                first = len(points)
                for x, y in ((-w + c, t - c), (w - c, t - c), (w - c, -t + c), (-w + c, -t + c)):
                    p = spot(stops[i], (x, y), 0.0)
                    points.append(p)
                    normals.append(along * way)
                    uvs.append((y * 0.4, x))
                loop = [first, first + 1, first + 2, first + 3]
                faces.append(loop[::-1] if way < 0 else loop)
                if c > 0:
                    for k in range(4) if back else (0, 1, 3):
                        q = (loop[k], loop[(k + 1) % 4], ring + 2 * k + 1, ring + 2 * k)
                        faces.append(q[::-1] if way > 0 else q)
                    # The tips of the corners, where they are large enough to see.
                    for k in (range(4) if back else (0, 3)) if c >= 0.01 else ():
                        q = (loop[(k + 1) % 4], ring + (2 * k + 2) % 8, ring + 2 * k + 1)
                        faces.append(q[::-1] if way > 0 else q)
        self.add(points, normals, uvs, faces)

    def box(self, low, high, chamfer=0.004, cuts=1, grain=0, back=True):
        """A box along the axes, its grain along x (0), y (1) or z (2). Without
        a `back` nobody sees its underside."""
        low, high = np.asarray(low, float), np.asarray(high, float)
        m, d = (low + high) / 2, high - low
        way = np.eye(3)[grain]
        face, wide, thick = ((0, 0, 1), d[1], d[2]) if grain == 0 else \
            ((0, 0, 1), d[0], d[2]) if grain == 1 else ((0, -1, 0), d[0], d[1])
        self.beam(m - way * d[grain] / 2, m + way * d[grain] / 2, wide, thick, face, chamfer, cuts,
                  back=back)

    def tube(self, path, radius, sides=6, caps=False):
        path = [np.asarray(p, float) for p in path]
        radii = radius if isinstance(radius, (list, tuple)) else [radius] * len(path)
        points, normals, uvs, faces = [], [], [], []
        side, run = None, 0.0
        for i, p in enumerate(path):
            way = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
            if side is None:
                side = unit(np.cross(way, (0, 0, 1) if abs(way[2]) < 0.8 else (0, 1, 0)))
            side = unit(side - way * (side @ way))
            up = np.cross(way, side)
            if i:
                run += np.linalg.norm(p - path[i - 1])
            for k in range(sides + 1):
                a = 2 * np.pi * k / sides
                out = side * np.cos(a) + up * np.sin(a)
                points.append(p + out * radii[i])
                normals.append(out)
                uvs.append((run, k / sides * 2 * np.pi * max(radii)))
        ring = sides + 1
        for i in range(len(path) - 1):
            for k in range(sides):
                a, b = i * ring + k, i * ring + k + 1
                faces.append((a, b, b + ring, a + ring))
        self.add(points, normals, uvs, faces)
        if caps:
            for i, s in ((0, -1), (len(path) - 1, 1)):
                way = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]) * s
                loop = points[i * ring:i * ring + sides]
                order = list(range(sides))
                self.add(loop, [way] * sides, [(q[0] * 0.5, q[1] * 0.5) for q in loop],
                         [order if s > 0 else order[::-1]])

    def lathe(self, profile, sides=12, centre=(0, 0, 0)):
        """Something turned: `profile` is (radius, height) from the bottom up,
        outside to the right of the way it goes."""
        points, normals, uvs, faces = [], [], [], []
        run = 0.0
        profile = [np.asarray(p, float) for p in profile]
        slopes = []
        for p, q in zip(profile[:-1], profile[1:]):
            d = unit(q - p)
            slopes.append(np.array((d[1], -d[0])))
        for i in range(len(profile) - 1):
            step = np.linalg.norm(profile[i + 1] - profile[i])
            for end in (0, 1):
                j = i + end
                n = slopes[i]
                # Soft where the profile bends little, sharp where it turns.
                other = slopes[i - 1] if end == 0 and i > 0 else \
                    slopes[i + 1] if end == 1 and i + 1 < len(slopes) else n
                if n @ other > 0.6:
                    n = unit(n + other)
                for k in range(sides + 1):
                    a = 2 * np.pi * k / sides
                    points.append((centre[0] + profile[j][0] * np.cos(a),
                                   centre[1] + profile[j][0] * np.sin(a), centre[2] + profile[j][1]))
                    normals.append((n[0] * np.cos(a), n[0] * np.sin(a), n[1]))
                    uvs.append((run + step * end, k / sides * 2 * np.pi * 0.2))
            run += step
            o = i * 2 * (sides + 1)
            for k in range(sides):
                faces.append((o + k, o + k + 1, o + k + sides + 2, o + k + sides + 1))
        self.add(points, normals, uvs, faces)

    def grid(self, rows, uv=None, both=False, flat=False, age=None, flip=False):
        """A sheet through `rows` of points. Its front is where the rows go to
        the right and one after another up. `both` gives it a back. `age` may
        be one number for each point."""
        rows = np.asarray(rows, float)
        h, w = rows.shape[:2]
        du = np.gradient(rows, axis=1) if w > 1 else 0
        dv = np.gradient(rows, axis=0)
        n = np.cross(du, dv)
        n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
        if flip:
            n = -n
        if uv is None:
            u = np.concatenate([np.zeros((h, 1)), np.cumsum(np.linalg.norm(
                np.diff(rows, axis=1), axis=-1), 1)], 1)
            v = np.concatenate([np.zeros((1, w)), np.cumsum(np.linalg.norm(
                np.diff(rows, axis=0), axis=-1), 0)], 0)
            uv = np.stack([u, v], -1)
        uv = np.asarray(uv, float)
        faces = [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i)
                 for j in range(h - 1) for i in range(w - 1)]
        if flip:
            faces = [f[::-1] for f in faces]
        ages = None if age is None else np.asarray(age, float).reshape(-1)
        for side in (1, -1) if both else (1,):
            points = rows + (n * -0.002 if side < 0 else 0)
            self.add(points.reshape(-1, 3), (n * side).reshape(-1, 3), uv.reshape(-1, 2),
                     faces if side > 0 else [f[::-1] for f in faces], ages)

    def panel(self, corner, right, up, grain=1, cuts=(1, 1), both=False):
        """A flat sheet from `corner`, seen from where `right` and `up` say. Its
        grain runs along `right` (0) or `up` (1)."""
        corner, right, up = (np.asarray(v, float) for v in (corner, right, up))
        s = np.linspace(0, 1, cuts[0] + 1)
        t = np.linspace(0, 1, cuts[1] + 1)
        rows = corner + s[None, :, None] * right + t[:, None, None] * up
        u, v = np.meshgrid(s * np.linalg.norm(right), t * np.linalg.norm(up))
        self.grid(rows, np.stack([v, u] if grain else [u, v], -1), both)

    def sign(self, corner, right, up, box, cuts=1):
        """A picture from the sheet of signs, `box` = (left, top, right, bottom)."""
        kept = self.stuff
        self.stuff = SIGN
        corner, right, up = (np.asarray(v, float) for v in (corner, right, up))
        s = np.linspace(0, 1, cuts + 1)
        rows = np.stack([corner + s[:, None] * right, corner + s[:, None] * right + up])
        l, t, r, b = box
        uv = np.stack([np.stack([l + (r - l) * s, np.full_like(s, b)], -1),
                       np.stack([l + (r - l) * s, np.full_like(s, t)], -1)])
        self.grid(rows, uv)
        self.stuff = kept

    def pane(self, corners, colour=(0.75, 0.88, 0.92), alpha=0.16):
        """A pane of glass between four corners, seen from both sides."""
        points, colours, faces = self.veil
        o = len(points)
        for c in corners:
            points.append(np.array((*c, 1.0)) @ self.at.T[:, :3])
            colours.append((*colour, alpha))
        faces += [(o, o + 1, o + 2), (o, o + 2, o + 3), (o, o + 2, o + 1), (o, o + 3, o + 2)]

    # --- light and the file ------------------------------------------------------

    def arrays(self):
        return [np.concatenate(a) for a in (self.points, self.normals, self.uvs, self.colours,
                                            self.kinds)]

    def triangles(self):
        return len(self.faces) + len(self.veil[2])


def mirrored(shape):
    """Turns a shape round so that its right is its left."""
    flip = np.array((-1.0, 1.0, 1.0))
    shape.points = [p * flip for p in shape.points]
    shape.normals = [n * flip for n in shape.normals]
    shape.middles = [m * flip for m in shape.middles]
    shape.faces = [f[::-1] for f in shape.faces]
    points, colours, faces = shape.veil
    shape.veil = ([p * flip for p in points], colours, [f[::-1] for f in faces])
    return shape


def tree(shapes):
    """What keeps the sky off: shapes, each with how far along x it is moved, or
    with the matrix that moves it."""
    points, faces, count = [], [], 0
    for shape, x in shapes:
        p = np.concatenate(shape.points)
        p = p + (x, 0, 0) if np.ndim(x) == 0 else p @ x[:3, :3].T + x[:3, 3]
        points.append(p)
        turned = np.ndim(x) > 0 and np.linalg.det(x[:3, :3]) < 0
        faces += [tuple(i + count for i in (f[::-1] if turned else f)) for f in shape.faces]
        count += len(p)
    ground = [(-60, -60, 0), (60, -60, 0), (60, 60, 0), (-60, 60, 0)]
    faces += [(count, count + 1, count + 2), (count, count + 2, count + 3)]
    return BVHTree.FromPolygons([Vector(p) for p in np.concatenate(points + [ground])], faces)


def _rays(count):
    """Ways into the half room over a surface, more of them the steeper."""
    i = np.arange(count) + 0.5
    r, a = np.sqrt(i / count), np.pi * (1 + 5 ** 0.5) * i
    return np.stack([r * np.cos(a), r * np.sin(a), np.sqrt(1 - i / count)], -1)


## Bars that cover a point of a sheet are no thicker than this.
INSIDE = 0.2


def open_sky(points, normals, wood, reach, count=48):
    """How much of its surroundings each point sees, up to `reach` metres."""
    ways = _rays(count)
    out = np.empty(len(points))
    cast = wood.ray_cast
    for i, (p, n) in enumerate(zip(points, normals)):
        side = unit(np.cross(n, (0.3, 0.9, 0.2) if abs(n[0]) < 0.9 else (0, 1, 0.1)))
        up = np.cross(n, side)
        at = Vector(p + n * 0.006)
        seen = 0.0
        for d in ways @ np.stack([side, up, n]):
            d = Vector(d)
            _, face, _, hit = cast(at, d, reach)
            if hit is not None and hit < INSIDE and face.dot(d) > 0.0:
                # The point is in a bar that was laid over its sheet: go on from
                # where the way leaves the bar, or the dark in there would spread.
                past = hit + 0.004
                hit = cast(at + d * past, d, reach)[3]
                hit = None if hit is None or hit + past > reach else hit + past
            seen += 1.0 if hit is None else 0.75 * (hit / reach) ** 1.5
        out[i] = seen / count
    return out


def shade(shape, around=(), reach=1.6, count=48, strength=0.9):
    """Works out how much of the sky every point of a shape sees, between the
    shapes `around` it. Points where parts meet are looked at a little nearer to
    the middle of their part, or the dark there would run along all of it."""
    wood = tree([(shape, 0.0)] + list(around))
    points, normals = shape.arrays()[:2]
    middles = np.concatenate(shape.middles)
    way = middles - points
    way -= normals * np.einsum("ij,ij->i", way, normals)[:, None]
    far = np.linalg.norm(way, axis=1, keepdims=True)
    points = points + way / np.maximum(far, 1e-9) * np.minimum(far * 0.4, 0.06)
    shape.sky = 1.0 - (1.0 - open_sky(points, normals, wood, reach, count)) * strength


def shade_on_ground(shape, wood, x0, x1, y0, y1, step=0.55, reach=2.6, dark=0.72, height=0.012):
    """The dark on the ground under and beside what is built, as a veil."""
    nx, ny = max(1, round((x1 - x0) / step)), max(1, round((y1 - y0) / step))
    xs, ys = np.linspace(x0, x1, nx + 1), np.linspace(y0, y1, ny + 1)
    spots = np.array([(x, y, 0.004) for y in ys for x in xs])
    seen = open_sky(spots, np.tile((0.0, 0.0, 1.0), (len(spots), 1)), wood, reach, 64)
    alpha = np.clip((0.97 - seen) * 1.05, 0, 1) * dark
    points, colours, faces = shape.veil
    o, w = len(points), nx + 1
    # First of all: what is above it is drawn over it.
    new = [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i)
           for j in range(ny) for i in range(nx)
           if max(alpha[j * w + i], alpha[j * w + i + 1], alpha[(j + 1) * w + i],
                  alpha[(j + 1) * w + i + 1]) > 0.004]
    points += [np.array((x, y, height)) for x, y, _ in spots]
    colours += [(0.02, 0.018, 0.015, a) for a in alpha]
    faces[:0] = [t for a, b, c, d in new for t in ((o + a, o + b, o + c), (o + a, o + c, o + d))]


def write(path, shapes):
    """Writes shapes into one glb, each a mesh with the surface "solid" and, if
    it has one, "veil". In the axes of the game: x, up, towards the pitch."""
    blob, views, accessors = bytearray(), [], []

    def add(array, kind, component, target, normalized=False, limits=False):
        blob.extend(b"\0" * (-len(blob) % 4))
        data = array.tobytes()
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(data), target=target))
        blob.extend(data)
        a = dict(bufferView=len(views) - 1, componentType=component, count=len(array), type=kind)
        if normalized:
            a["normalized"] = True
        if limits:
            a["min"], a["max"] = array.min(0).tolist(), array.max(0).tolist()
        accessors.append(a)
        return len(accessors) - 1

    def game(a):
        a = np.asarray(a, float)
        return np.stack([a[:, 0], a[:, 2], -a[:, 1]], -1).astype(np.float32)

    def index(faces, count):
        kind, component = (np.uint16, 5123) if count < 65536 else (np.uint32, 5125)
        return add(np.asarray(faces, kind).reshape(-1), "SCALAR", component, 34963)

    meshes, nodes = [], []
    for name, shape in shapes.items():
        points, normals, uvs, colours, kinds = shape.arrays()
        # Tiles are the same wherever a part begins on them.
        colour = np.concatenate([colours, shape.sky[:, None]], 1)
        attributes = dict(
            POSITION=add(game(points), "VEC3", 5126, 34962, limits=True),
            NORMAL=add(game(normals), "VEC3", 5126, 34962),
            TEXCOORD_0=add(uvs.astype(np.float32), "VEC2", 5126, 34962),
            TEXCOORD_1=add(np.round(np.clip(kinds, 0, 1) * 65535).astype(np.uint16), "VEC2", 5123,
                           34962, True),
            COLOR_0=add(np.round(np.clip(colour, 0, 1) * 255).astype(np.uint8), "VEC4", 5121,
                        34962, True))
        parts = [dict(attributes=attributes, indices=index(shape.faces, len(points)), material=0)]
        spots, tints, faces = shape.veil
        if faces:
            up = np.tile(np.float32((0, 1, 0)), (len(spots), 1))
            attributes = dict(
                POSITION=add(game(spots), "VEC3", 5126, 34962, limits=True),
                NORMAL=add(up, "VEC3", 5126, 34962),
                COLOR_0=add(np.round(np.array(tints) * 255).astype(np.uint8), "VEC4", 5121, 34962,
                            True))
            parts.append(dict(attributes=attributes, indices=index(faces, len(spots)), material=1))
        nodes.append(dict(name=name, mesh=len(meshes)))
        meshes.append(dict(name=name, primitives=parts))
        print("%-14s %6d triangles, %6d points" % (name, shape.triangles(),
                                                   len(points) + len(spots)))
    file = dict(asset=dict(version="2.0", generator="Bolzplatz 27, blender/stands",
                           copyright="Bolzplatz 27 contributors, CC BY-SA 4.0"),
                scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes,
                materials=[dict(name="solid"), dict(name="veil", alphaMode="BLEND")],
                accessors=accessors, bufferViews=views, buffers=[dict(byteLength=len(blob))])
    text = json.dumps(file, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob.extend(b"\0" * (-len(blob) % 4))
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
    print("wrote %s, %d KB" % (path, (28 + len(text) + len(blob)) // 1024))


def check(name, shape):
    """Says so if a face does not look where its normals do."""
    points, normals = shape.arrays()[:2]
    f = np.array(shape.faces)
    a, b, c = points[f[:, 0]], points[f[:, 1]], points[f[:, 2]]
    way = np.cross(b - a, c - a)
    area = np.linalg.norm(way, axis=1)
    looks = np.einsum("ij,ij->i", way, normals[f].sum(1))
    wrong = (looks < 0) & (area > 1e-7)
    if wrong.any():
        spots = (a[wrong] + b[wrong] + c[wrong]) / 3
        print("%s: %d of %d faces look the wrong way, one at %s" % (
            name, wrong.sum(), len(f), np.round(spots[0], 2)))
