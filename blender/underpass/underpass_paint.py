# SPDX-License-Identifier: GPL-2.0-or-later
"""Paint on walls: pictures made of flat shapes, one over the other, that end
up as a single thin skin in which nothing lies twice. Imported by the other
scripts; underpass_murals.py draws with it."""
import math

import bmesh
import mathutils
import numpy as np

import ashore

INK, BONE = (0.13, 0.13, 0.17), (0.84, 0.82, 0.74)
TEAL, PETROL = (0.25, 0.5, 0.52), (0.13, 0.27, 0.34)
CORAL, OCHRE = (0.76, 0.41, 0.35), (0.78, 0.6, 0.3)
PLUM, ROSE = (0.36, 0.26, 0.42), (0.74, 0.54, 0.58)
SKY, LEAF = (0.5, 0.64, 0.7), (0.4, 0.5, 0.33)
## The colour of the ground, which the game puts in.
ACCENT = "accent"


def smooth(points, steps=5, closed=True):
    """A soft line through some points."""
    p = np.asarray(points, dtype=float)
    n = len(p)
    out = []
    for i in range(n if closed else n - 1):
        if closed:
            a, b, c, d = p[i - 1], p[i], p[(i + 1) % n], p[(i + 2) % n]
        else:
            a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, n - 1)]
        for k in range(steps):
            t = k / steps
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                              + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed:
        out.append(p[-1])
    return [tuple(q) for q in out]


def _clip(points, low, wide, high):
    """What of an outline lies on the picture."""
    for axis, edge, keep in ((0, 0.0, 1), (0, wide, -1), (1, low, 1), (1, high, -1)):
        out = []
        for i, q in enumerate(points):
            last = points[i - 1]
            here, before = (q[axis] - edge) * keep, (last[axis] - edge) * keep
            if (here >= 0.0) != (before >= 0.0):
                t = before / (before - here)
                out.append((last[0] + (q[0] - last[0]) * t, last[1] + (q[1] - last[1]) * t))
            if here >= 0.0:
                out.append(q)
        points = out
        if len(points) < 3:
            return []
    return points


class Picture:
    """Shapes of paint on a wall of some size, from its lower left corner."""

    def __init__(self, wide, high):
        self.wide, self.high = wide, high
        ## Where the picture ends below: only what ran down goes further.
        self.low = 0.0
        self._shapes, self._tones = [], []

    def fill(self, points, paint):
        """A flat shape. It must not cross itself."""
        kept = []
        for q in _clip([(float(x), float(y)) for x, y in points], self.low, self.wide, self.high):
            if not kept or math.dist(q, kept[-1]) > 0.004:
                kept.append(q)
        if len(kept) >= 3 and math.dist(kept[0], kept[-1]) <= 0.004:
            kept.pop()
        if len(kept) < 3:
            return
        if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(kept, kept[1:] + kept[:1])) < 0.0:
            kept.reverse()
        if paint not in self._tones:
            self._tones.append(paint)
        self._shapes.append((kept, self._tones.index(paint)))

    def box(self, x0, y0, x1, y1, paint):
        self.fill([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], paint)

    def soft(self, points, paint, steps=5):
        self.fill(smooth(points, steps), paint)

    def round(self, x, y, r, paint, sides=20, squash=1.0, lean=0.0, start=0.0, sweep=360.0):
        """A disc, an egg or a slice of one."""
        whole = sweep >= 359.9
        a = np.radians(start + sweep * np.arange(sides + (0 if whole else 1)) / sides)
        c, s = math.cos(math.radians(lean)), math.sin(math.radians(lean))
        ring = [(x + math.cos(t) * r * c - math.sin(t) * r * squash * s,
                 y + math.cos(t) * r * s + math.sin(t) * r * squash * c) for t in a]
        self.fill(ring if whole else [(x, y)] + ring, paint)

    def star(self, x, y, r, paint, points=5, inner=0.42, turn=0.0):
        self.fill([(x + math.sin(math.radians(turn) + math.pi * i / points) * r * (1.0 if i % 2 == 0 else inner),
                    y + math.cos(math.radians(turn) + math.pi * i / points) * r * (1.0 if i % 2 == 0 else inner))
                   for i in range(2 * points)], paint)

    def band(self, path, wide, paint, steps=4):
        """A stroke of a broad brush along a soft line; `wide` may be one
        width or one for every point."""
        line = np.asarray(smooth(path, steps, closed=False))
        widths = np.interp(np.linspace(0, 1, len(line)), np.linspace(0, 1, len(path)),
                           np.broadcast_to(np.asarray(wide, dtype=float), (len(path),)))
        ahead = np.gradient(line, axis=0)
        ahead /= np.maximum(np.linalg.norm(ahead, axis=1, keepdims=True), 1e-9)
        side = np.stack([-ahead[:, 1], ahead[:, 0]], -1) * widths[:, None] / 2
        # Piece by piece, so that a curl may cross itself.
        cut = max(4, len(line) // 4)
        for i in range(0, len(line) - 1, cut):
            part = slice(i, min(i + cut, len(line) - 1) + 1)
            self.fill(list(map(tuple, line[part] + side[part])) + list(map(tuple, (line[part] - side[part])[::-1])),
                      paint)

    def drips(self, x0, x1, y, paint, rng, many=6, long=(0.2, 0.9), wide=(0.03, 0.06)):
        """Paint that ran down from a line."""
        low, self.low = self.low, 0.0
        for _ in range(many):
            x, w, deep = rng.uniform(x0, x1), rng.uniform(*wide), rng.uniform(*long)
            self.fill([(x - w, y + 0.03), (x - w * 0.8, y - deep), (x - w * 0.9, y - deep - w), (x, y - deep - w * 2.2),
                       (x + w * 0.9, y - deep - w), (x + w * 0.8, y - deep), (x + w, y + 0.03)], paint)
        self.low = low

    def ball(self, x, y, r, light=BONE, dark=INK, turn=0.0):
        """A football."""
        self.round(x, y, r * 1.07, dark, 24)
        self.round(x, y, r, light, 24)
        self.fill([(x + math.sin(math.radians(turn + 72 * i)) * r * 0.36,
                    y + math.cos(math.radians(turn + 72 * i)) * r * 0.36)
                   for i in range(5)], dark)
        for i in range(5):
            a = math.radians(turn + 72 * i)
            s, c = math.sin(a), math.cos(a)
            self.fill([(x + s * r * 0.3 - c * r * 0.035, y + c * r * 0.3 + s * r * 0.035),
                       (x + s * r * 0.3 + c * r * 0.035, y + c * r * 0.3 - s * r * 0.035),
                       (x + s * r * 0.74 + c * r * 0.035, y + c * r * 0.74 - s * r * 0.035),
                       (x + s * r * 0.74 - c * r * 0.035, y + c * r * 0.74 + s * r * 0.035)], dark)
            ring = [(0.7, -14.0), (0.7, 14.0), (0.995, 24.0), (0.995, 8.0), (0.995, -8.0), (0.995, -24.0)]
            self.fill([(x + math.sin(a + math.radians(d)) * r * k, y + math.cos(a + math.radians(d)) * r * k)
                       for k, d in ring], dark)

    def lay(self, kit, layer="plaster", density=14.0, place=None, folds=(), proud=0.012, size=1.0):
        """Puts the picture on a kit, at z `proud`, or where `place` says for
        every point; the skin bends at the lines x in `folds`."""
        if not self._shapes:
            return
        points, rings = [], []
        for ring, _ in self._shapes:
            rings.append(list(range(len(points), len(points) + len(ring))))
            points.extend(mathutils.Vector(q) for q in ring)
        lines = []
        for x in folds:
            lines.append((len(points), len(points) + 1))
            points += [mathutils.Vector((x, -0.01)), mathutils.Vector((x, self.high + 0.01))]
        found, _, faces, _, _, owners = mathutils.geometry.delaunay_2d_cdt(points, lines, rings, 1, 1e-4)
        skin = bmesh.new()
        corners = [skin.verts.new((q.x, q.y, 0.0)) for q in found]
        folds = sorted(folds)
        for ring, owner in zip(faces, owners):
            if not owner:
                continue
            middle = sum(found[i].x for i in ring) / len(ring)
            tone = self._shapes[max(owner)][1]
            try:
                face = skin.faces.new([corners[i] for i in ring])
            except ValueError:
                continue
            face.material_index = tone * 32 + sum(1 for f in folds if f < middle)
            face.normal_update()
            if face.normal.z < 0.0:
                face.normal_flip()
        bmesh.ops.dissolve_limit(skin, angle_limit=0.005, verts=skin.verts, edges=skin.edges, delimit={"MATERIAL"})
        bmesh.ops.triangulate(skin, faces=skin.faces, quad_method="BEAUTY", ngon_method="BEAUTY")
        skin.verts.index_update()
        place = place or (lambda x, y: (x, y, proud))
        lit = density > 0.0
        chart = ashore._chart(kit, self.wide, self.high, density) if lit else 0
        before = kit.density
        by_tone = {}
        for face in skin.faces:
            by_tone.setdefault(face.material_index // 32, []).append([v.index for v in face.verts])
        flat = [v.co[:2] for v in skin.verts]
        for tone, mine in by_tone.items():
            paint = self._tones[tone]
            if paint == ACCENT:
                kit.use(layer, (0.94, 0.94, 0.94), ACCENT, size)
            else:
                kit.use(layer, paint, size=size)
            used = sorted({i for f in mine for i in f})
            number = {i: k for k, i in enumerate(used)}
            uv = [flat[i] for f in mine for i in f]
            kit.density = 1.0 if lit else 0.0
            kit.add([place(*flat[i]) for i in used], [[number[i] for i in f] for f in mine], uv,
                    uv if lit else None, [chart - len(kit.charts)] * len(mine), [])
        kit.density = before
        skin.free()


def bubbles(picture, x, y, wide, high, fill, line, rng, glow=None, count=5):
    """Quick work with two cans: soft shapes that lean on each other, with a
    thick line around, some light on top, and here and there one that looks
    back."""
    shapes = []
    step = wide / count
    for i in range(count):
        cx = x + step * (i + 0.5)
        cy = y + high * rng.uniform(0.46, 0.54)
        rx, ry = step * rng.uniform(0.58, 0.72), high * rng.uniform(0.42, 0.52)
        ring = []
        for k in range(8):
            a = 2 * math.pi * k / 8
            r = rng.uniform(0.84, 1.14)
            square = 1.0 / max(abs(math.cos(a)), abs(math.sin(a))) ** 0.55
            ring.append((math.cos(a) * rx * r * square * 0.86, math.sin(a) * ry * r * square * 0.86))
        shapes.append((cx, cy, ring, rng.uniform(-8.0, 8.0)))

    def put(one, grow, paint, dx=0.0, dy=0.0):
        cx, cy, ring, lean = one
        c, s = math.cos(math.radians(lean)), math.sin(math.radians(lean))
        out = []
        for px, py in ring:
            far = math.hypot(px, py)
            k = (far + grow) / far
            out.append((cx + dx + (px * c - py * s) * k, cy + dy + (px * s + py * c) * k))
        picture.soft(out, paint, 4)

    if glow is not None:
        for one in shapes:
            put(one, 0.2, glow)
    for one in shapes:
        put(one, 0.1, line, 0.07, -0.07)
    order = list(range(count))
    for i in order[::2] + order[1::2]:
        put(shapes[i], 0.075, line)
        put(shapes[i], 0.0, fill)
        cx, cy, ring, _ = shapes[i]
        rx, ry = max(q[0] for q in ring), max(q[1] for q in ring)
        if i == count // 2:
            for s in (-1, 1):
                picture.round(cx + s * rx * 0.3, cy + ry * 0.05, rx * 0.25, line, 12, squash=1.25)
                picture.round(cx + s * rx * 0.3, cy + ry * 0.05, rx * 0.19, BONE, 12, squash=1.25)
                picture.round(cx + s * rx * 0.3 + rx * 0.06, cy, rx * 0.09, line, 8)
            picture.band([(cx - rx * 0.3, cy - ry * 0.42), (cx, cy - ry * 0.54), (cx + rx * 0.34, cy - ry * 0.36)],
                         0.045, line, 3)
        else:
            for k in range(3):
                picture.round(cx + rx * (0.34 - 0.2 * k), cy - ry * (0.34 + 0.13 * k), rx * (0.07 + 0.025 * k), line, 7)
        picture.band([(cx - rx * 0.62, cy + ry * 0.28), (cx - rx * 0.5, cy + ry * 0.6),
                      (cx - rx * 0.15, cy + ry * 0.74)],
                     [0.03, 0.07, 0.03], BONE, 3)
